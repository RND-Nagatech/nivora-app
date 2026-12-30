import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/features/business/data/business_repository_impl.dart';
import 'package:nivora/features/home/data/models/dashboard_model.dart';
import 'package:nivora/features/inspections/data/inspections_repository_impl.dart';
import 'package:nivora/features/inspections/domain/inspection.dart';
import 'package:nivora/features/penitipan/data/datasources/consignments_remote_source.dart';
import 'package:nivora/features/penitipan/data/repositories/consignments_repository_impl.dart';
import 'package:nivora/features/products/data/models/product_model.dart';
import 'package:nivora/features/reminders/data/reminders_repository_impl.dart';
import 'package:nivora/features/reports/data/datasources/reports_remote_source.dart';
import 'package:nivora/features/reports/data/repositories/reports_repository_impl.dart';
import 'package:nivora/features/reports/data/services/pdf_report_writer.dart';
import 'package:nivora/features/reports/data/services/xlsx_report_writer.dart';
import 'package:nivora/features/reports/domain/entities/report.dart';
import 'package:nivora/features/reports/domain/entities/report_table.dart';
import 'package:nivora/features/stores/data/stores_repository_impl.dart';
import 'package:nivora/features/subscriptions/data/subscriptions_repository_impl.dart';
import 'package:nivora/shared/network/api_client.dart';
import 'package:nivora/shared/network/api_config.dart';
import 'package:nivora/shared/network/token_store.dart';

// Responses captured from the real isolated HTTP audit, with no credentials.
class _Tokens implements TokenStore {
  @override
  int get generation => 0;
  @override
  Future<String?> readAccessToken() async => 'fixture-only';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FixtureAdapter implements HttpClientAdapter {
  final Map<String, dynamic> fixtures;
  final bool empty;
  _FixtureAdapter(this.fixtures, this.empty);
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path.replaceFirst('/api/v1', '');
    final key = '${empty ? 'empty' : ''}$path';
    if (!fixtures.containsKey(key)) throw StateError('Fixture missing: $key');
    return ResponseBody.fromString(
      jsonEncode({'data': fixtures[key]}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixtures =
      jsonDecode(File('test/fixtures/http_features.json').readAsStringSync())
          as Map<String, dynamic>;
  ApiClient api({bool empty = false}) => ApiClient(
    Dio()..httpClientAdapter = _FixtureAdapter(fixtures, empty),
    const ApiConfig(rawBaseUrl: 'https://api.example.test', releaseMode: true),
    _Tokens(),
  );
  final productPath = fixtures.keys.firstWhere(
    (key) => key.startsWith('/products/'),
  );
  final consignmentPath = fixtures.keys.firstWhere(
    (key) => key.startsWith('/consignments/PTP-') && !key.endsWith('/receipt'),
  );

  test('actual empty API envelopes reach all empty-state adapters', () async {
    final client = api(empty: true);
    expect(await StoresRepositoryImpl(client).list(''), isEmpty);
    final consignments = ConsignmentsRepositoryImpl(
      ConsignmentsRemoteSource(client),
    );
    expect((await consignments.list()).items, isEmpty);
    expect((await consignments.list()).summary.totalConsignments, 0);
    expect(await RemindersRepositoryImpl(client).list(), isEmpty);
    expect(
      (await SubscriptionsRepositoryImpl(client).current()).workspaceReady,
      false,
    );
    expect(
      DashboardModel.parse(fixtures['empty/reports/dashboard']).totalSales,
      0,
    );
  });

  test(
    'populated store, business and product contracts preserve fields',
    () async {
      final client = api();
      final stores = await StoresRepositoryImpl(client).list('');
      expect(stores.single.picName, 'PIC Audit');
      expect(stores.single.phone, '081234567890');
      final business = await BusinessRepositoryImpl(client).current();
      expect(business?.receiptName, 'Struk Audit');
      final product = ProductModel.parse(fixtures[productPath]);
      expect(product.stock, 91);
      expect(product.referencePrice, 9500);
      expect(product.hasPhoto, true);
    },
  );

  test(
    'consignment list, form options, details and receipt parse real snapshots',
    () async {
      final repo = ConsignmentsRepositoryImpl(ConsignmentsRemoteSource(api()));
      final list = await repo.list();
      expect(list.summary.totalConsignments, 1);
      expect(list.summary.totalValue, 80000);
      final options = await repo.options();
      expect(options.products.single.baseReferencePrice, 9500);
      expect(options.products.single.productionDate, isNotNull);
      expect(options.products.single.expiryDate, isNotNull);
      final receipt = await repo.receipt(consignmentPath.split('/').last);
      expect(receipt.businessName, 'Struk Audit');
      expect(receipt.detail.items.single.unitPrice, 8000);
    },
  );

  test(
    'home, expiry reminders and inspection batch agree on actual stock',
    () async {
      final client = api();
      final home = DashboardModel.parse(fixtures['/reports/dashboard']);
      expect(home.soldUnits, 6);
      expect(home.totalSales, 48000);
      expect(home.outstanding, 0);
      expect(home.consignedQty, 1);
      final reminders = await RemindersRepositoryImpl(client).list();
      expect(reminders.single.type, 'expiry');
      final repo = InspectionsRepositoryImpl(client);
      expect(
        (await repo.list(
          const InspectionQuery(view: InspectionListView.stores),
          1,
        )).stores.single.quantity,
        1,
      );
      expect(
        (await repo.list(
          const InspectionQuery(view: InspectionListView.batches),
          1,
        )).batches.single.available,
        1,
      );
      expect((await repo.batch(reminders.single.id)).unitPrice, 8000);
    },
  );

  for (final kind in ReportKind.values) {
    test(
      '${kind.key} uses backend rows for styled PDF and XLSX exports',
      () async {
        final raw = fixtures['/reports/analytics/${kind.key}'] as Map;
        final report = await ReportsRepositoryImpl(
          ReportsRemoteSource(api()),
        ).load(kind, raw['month'] as String);
        expect(report.rows.length, (raw['rows'] as List).length);
        expect(report.amount, (raw['summary'] as Map)['amount'] ?? 0);
        final table = ReportTable.fromReport(report);
        final pdf = await const PdfReportWriter().generate(report, table);
        expect(ascii.decode(pdf.take(5).toList()), '%PDF-');
        final xlsx = const XlsxReportWriter().generate(report, table);
        final archive = ZipDecoder().decodeBytes(xlsx);
        final xml = utf8.decode(
          archive.findFile('xl/worksheets/sheet1.xml')!.content,
        );
        expect(xml, contains(kind.title.replaceAll('&', '&amp;')));
        expect(xml, contains('<v>'));
        expect(xml, isNot(contains('<f>')));
        final output = Platform.environment['NIVORA_EXPORT_AUDIT_DIR'];
        if (output != null) {
          await File('$output/${kind.key}.pdf').writeAsBytes(pdf);
          await File('$output/${kind.key}.xlsx').writeAsBytes(xlsx);
        }
      },
    );
  }
}
