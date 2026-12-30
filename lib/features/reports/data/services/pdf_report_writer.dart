import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../domain/entities/report.dart';
import '../../domain/entities/report_table.dart';

class PdfReportWriter {
  const PdfReportWriter();

  static final _green = PdfColor.fromInt(0xFF087E32);
  static final _dark = PdfColor.fromInt(0xFF18392A);
  static final _muted = PdfColor.fromInt(0xFF52675C);
  static final _pale = PdfColor.fromInt(0xFFEDF7EF);
  static final _line = PdfColor.fromInt(0xFFDCE8DF);

  Future<Uint8List> generate(
    Report report,
    ReportTable table, {
    Uint8List? logo,
  }) async {
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/receipt_fonts/NotoSans-Regular.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/receipt_fonts/NotoSans-Bold.ttf'),
    );
    final doc = pw.Document(
      title: report.kind.title,
      author: report.businessName ?? 'NIVORA',
      creator: 'NIVORA',
      subject: 'Laporan ${ReportFormat.month(report.month)}',
    );
    final normal = pw.TextStyle(font: regular, fontSize: 9, color: _dark);
    final strong = pw.TextStyle(font: bold, fontSize: 9, color: _dark);
    String display(Object value, String label) {
      if (value is! num) return value.toString();
      return ReportFormat.isMoney(label, report.kind)
          ? ReportFormat.money(value)
          : ReportFormat.number(value);
    }

    pw.Widget summaryCard((String, Object) item) => pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: _pale,
        borderRadius: pw.BorderRadius.circular(7),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            item.$1,
            style: pw.TextStyle(font: regular, color: _muted, fontSize: 8),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            display(item.$2, item.$1),
            style: pw.TextStyle(font: bold, color: _green, fontSize: 13),
          ),
        ],
      ),
    );
    pw.Widget cell(
      String value, {
      required bool header,
      required bool numeric,
    }) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 7),
      child: pw.Align(
        alignment: numeric ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
        child: pw.Text(
          value,
          style: header
              ? pw.TextStyle(font: bold, fontSize: 9, color: PdfColors.white)
              : normal,
        ),
      ),
    );
    final columns = table.headings.length;
    doc.addPage(
      pw.MultiPage(
        pageFormat: columns > 4 ? PdfPageFormat.a4.landscape : PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 28, 32, 28),
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        maxPages: 1000,
        header: (_) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 12),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                children: [
                  if (logo != null) ...[
                    pw.Image(pw.MemoryImage(logo), height: 24),
                    pw.SizedBox(width: 6),
                  ],
                  pw.Text(
                    'NIVORA',
                    style: pw.TextStyle(
                      font: bold,
                      fontSize: 15,
                      color: _green,
                    ),
                  ),
                  pw.Spacer(),
                  if (report.businessName?.trim().isNotEmpty == true)
                    pw.Flexible(
                      child: pw.Text(
                        report.businessName!,
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(
                          font: bold,
                          color: _muted,
                          fontSize: 10,
                        ),
                      ),
                    ),
                ],
              ),
              pw.SizedBox(height: 5),
              pw.Divider(color: _line, thickness: 1, height: 1),
            ],
          ),
        ),
        footer: (context) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 10),
          child: pw.Column(
            children: [
              pw.Divider(color: _line, thickness: 1, height: 1),
              pw.SizedBox(height: 5),
              pw.Row(
                children: [
                  pw.Text(
                    'NIVORA • Laporan operasional',
                    style: pw.TextStyle(
                      font: regular,
                      color: _muted,
                      fontSize: 8,
                    ),
                  ),
                  pw.Spacer(),
                  pw.Text(
                    'Halaman ${context.pageNumber} / ${context.pagesCount}',
                    style: pw.TextStyle(
                      font: regular,
                      color: _muted,
                      fontSize: 8,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        build: (_) => [
          pw.Text(
            report.kind.title,
            style: pw.TextStyle(font: bold, fontSize: 22, color: _dark),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            'Periode ${ReportFormat.month(report.month)}',
            style: pw.TextStyle(font: regular, fontSize: 10, color: _muted),
          ),
          if (report.storeFilter != null)
            pw.Text('Toko: ${report.storeFilter}', style: normal),
          if (report.productFilter != null)
            pw.Text('Produk: ${report.productFilter}', style: normal),
          pw.SizedBox(height: 15),
          pw.Text('Ringkasan', style: strong),
          pw.SizedBox(height: 6),
          for (var i = 0; i < table.summary.length; i += 3) ...[
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                for (
                  var j = i;
                  j < math.min(i + 3, table.summary.length);
                  j++
                ) ...[
                  if (j > i) pw.SizedBox(width: 7),
                  pw.Expanded(child: summaryCard(table.summary[j])),
                ],
              ],
            ),
            pw.SizedBox(height: 6),
          ],
          if ((report.kind == ReportKind.salesStores ||
                  report.kind == ReportKind.salesProducts) &&
              report.rows.any((r) => r.quantity > 0)) ...[
            pw.SizedBox(height: 8),
            pw.Text(
              'Terjual per ${report.kind == ReportKind.salesStores ? 'toko' : 'produk'}',
              style: strong,
            ),
            pw.SizedBox(height: 5),
            ..._bars(report, regular, bold),
          ],
          pw.SizedBox(height: 12),
          pw.Text('Rincian', style: strong),
          pw.SizedBox(height: 5),
          if (table.rows.isEmpty)
            pw.Text('Belum ada data pada periode ini.', style: normal)
          else
            pw.Table(
              defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
              columnWidths: {
                for (var i = 0; i < columns; i++)
                  i: pw.FlexColumnWidth(i == 0 ? 2 : 1),
              },
              children: [
                pw.TableRow(
                  repeat: true,
                  decoration: pw.BoxDecoration(color: _green),
                  children: [
                    for (var i = 0; i < columns; i++)
                      cell(table.headings[i], header: true, numeric: false),
                  ],
                ),
                for (var r = 0; r < table.rows.length; r++)
                  pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: r.isEven ? PdfColors.white : _pale,
                    ),
                    children: [
                      for (var c = 0; c < columns; c++)
                        cell(
                          display(table.rows[r][c], table.headings[c]),
                          header: false,
                          numeric: table.rows[r][c] is num,
                        ),
                    ],
                  ),
              ],
            ),
        ],
      ),
    );
    return doc.save();
  }

  List<pw.Widget> _bars(Report report, pw.Font regular, pw.Font bold) {
    final rows = report.rows.where((r) => r.quantity > 0).toList()
      ..sort((a, b) => b.quantity.compareTo(a.quantity));
    final max = rows.first.quantity;
    return [
      for (final row in rows.take(5))
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 4),
          child: pw.Row(
            children: [
              pw.SizedBox(
                width: 110,
                child: pw.Text(
                  row.name,
                  maxLines: 1,
                  overflow: pw.TextOverflow.clip,
                  style: pw.TextStyle(
                    font: regular,
                    fontSize: 8,
                    color: _muted,
                  ),
                ),
              ),
              pw.Expanded(
                child: pw.LinearProgressIndicator(
                  value: (row.quantity / max).toDouble(),
                  valueColor: _green,
                  backgroundColor: _pale,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.SizedBox(
                width: 55,
                child: pw.Text(
                  '${ReportFormat.number(row.quantity)} unit',
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(font: bold, fontSize: 8, color: _dark),
                ),
              ),
            ],
          ),
        ),
    ];
  }
}
