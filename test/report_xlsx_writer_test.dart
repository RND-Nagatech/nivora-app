import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/features/reports/data/services/xlsx_report_writer.dart';
import 'package:nivora/features/reports/domain/entities/report.dart';
import 'package:nivora/features/reports/domain/entities/report_table.dart';

void main() {
  test('styled workbook preserves numeric values and treats names as text', () {
    const report = Report(
      kind: ReportKind.salesStores,
      month: '2026-12',
      workspaceReady: true,
      businessName: 'Usaha A',
      storeFilter: 'Toko A',
      documents: 0,
      units: 6,
      amount: 48000,
      products: 1,
      stores: 0,
      destroyed: 0,
      destroyedValue: 0,
      paid: 0,
      outstanding: 0,
      statusCounts: {},
      rows: [
        ReportRow(id: 'T-1', name: '=1+1 & Toko', quantity: 6, amount: 48000),
      ],
    );
    final bytes = const XlsxReportWriter().generate(
      report,
      ReportTable.fromReport(report),
    );
    final archive = ZipDecoder().decodeBytes(bytes);
    String read(String name) => utf8.decode(archive.findFile(name)!.content);
    final sheet = read('xl/worksheets/sheet1.xml');
    final styles = read('xl/styles.xml');
    expect(sheet, contains('=1+1 &amp; Toko'));
    expect(sheet, isNot(contains('<f>')));
    expect(sheet, contains('<v>48000</v>'));
    expect(sheet, contains('state="frozen"'));
    expect(sheet, contains('<autoFilter'));
    expect(sheet, contains('Usaha A'));
    expect(sheet, contains('Toko A'));
    expect(styles, contains('numFmtId="165"'));
    expect(styles, contains('cellXfs count="18"'));
  });
}
