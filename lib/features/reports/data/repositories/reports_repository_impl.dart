import '../../domain/entities/report.dart';
import '../../domain/repositories/reports_repository.dart';
import '../datasources/reports_remote_source.dart';

class ReportsRepositoryImpl implements ReportsRepository {
  final ReportsRemoteSource remote;
  const ReportsRepositoryImpl(this.remote);

  @override
  Future<Report> load(
    ReportKind kind,
    String month, {
    String? storeId,
    String? productId,
  }) async {
    final raw = await remote.load(
      kind,
      month,
      storeId: storeId,
      productId: productId,
    );
    if (raw is! Map<String, dynamic> ||
        raw['summary'] is! Map ||
        raw['rows'] is! List ||
        raw['kind'] != kind.key ||
        raw['month'] != month ||
        raw['workspaceReady'] is! bool) {
      throw const FormatException('Format laporan tidak sesuai.');
    }
    final s = (raw['summary'] as Map).cast<String, dynamic>();
    num number(Map<String, dynamic> map, String key) => (map[key] as num?) ?? 0;
    final counts = (s['statusCounts'] as Map? ?? {}).cast<String, dynamic>();
    return Report(
      kind: kind,
      month: month,
      workspaceReady: raw['workspaceReady'] as bool,
      businessName: raw['businessName'] as String?,
      storeFilter: (raw['filters'] as Map?)?['store'] as String?,
      productFilter: (raw['filters'] as Map?)?['product'] as String?,
      documents: number(s, 'documents'),
      units: number(s, 'units'),
      amount: number(s, 'amount'),
      products: number(s, 'products'),
      stores: number(s, 'stores'),
      destroyed: number(s, 'destroyed'),
      destroyedValue: number(s, 'destroyedValue'),
      paid: number(s, 'paid'),
      outstanding: number(s, 'outstanding'),
      statusCounts: {
        for (final e in counts.entries) e.key: (e.value as num?) ?? 0,
      },
      rows: (raw['rows'] as List).map((value) {
        if (value is! Map<String, dynamic> ||
            value['id'] is! String ||
            value['name'] is! String) {
          throw const FormatException('Baris laporan tidak sesuai.');
        }
        return ReportRow(
          id: value['id'] as String,
          name: value['name'] as String,
          quantity: number(value, 'quantity'),
          amount: number(value, 'amount'),
          unit: value['unit'] as String?,
          reason: value['reason'] as String?,
          lastDate: value['lastDate'] as String?,
          remaining: number(value, 'remaining'),
          returned: number(value, 'returned'),
          destroyed: number(value, 'destroyed'),
          paid: number(value, 'paid'),
          outstanding: number(value, 'outstanding'),
        );
      }).toList(),
    );
  }

  @override
  Future<ReportOptions> options() async {
    final raw = await remote.options();
    if (raw is! Map || raw['stores'] is! List || raw['products'] is! List) {
      throw const FormatException('Pilihan filter tidak sesuai.');
    }
    List<ReportOption> parse(List values) => values
        .whereType<Map>()
        .map(
          (row) => ReportOption('${row['_id'] ?? ''}', '${row['name'] ?? ''}'),
        )
        .where((row) => row.id.isNotEmpty)
        .toList();
    return ReportOptions(
      parse(raw['stores'] as List),
      parse(raw['products'] as List),
    );
  }
}
