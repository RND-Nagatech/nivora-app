import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import '../../domain/entities/report.dart';
import '../../domain/entities/report_table.dart';

/// A styled, editable OpenXML workbook. Text is always inline text so names
/// beginning with a formula character cannot become executable formulas.
class XlsxReportWriter {
  const XlsxReportWriter();

  Uint8List generate(Report report, ReportTable table) {
    String xml(String text) => const HtmlEscape(
      HtmlEscapeMode.element,
    ).convert(text.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), ''));
    String column(int index) {
      var name = '';
      for (var n = index + 1; n > 0; n = (n - 1) ~/ 26) {
        name = String.fromCharCode(65 + (n - 1) % 26) + name;
      }
      return name;
    }

    final width = table.headings.length;
    final lastColumn = column(width - 1);
    final widths = [
      for (var c = 0; c < width; c++)
        (table.rows.fold<int>(table.headings[c].length + 3, (max, row) {
          final length = row[c] is String ? row[c].toString().length + 3 : 17;
          return length > max ? length : max;
        })).clamp(c == 0 ? 24 : 16, c == 0 ? 48 : 32),
    ];
    final rows = StringBuffer();
    final merges = <String>[];
    var rowNumber = 0;
    void row(List<(Object, int)> values, {double? height, bool merge = false}) {
      rowNumber++;
      rows.write(
        '<row r="$rowNumber"${height == null ? '' : ' ht="$height" customHeight="1"'}>',
      );
      for (var c = 0; c < values.length; c++) {
        final (value, style) = values[c];
        final ref = '${column(c)}$rowNumber';
        if (value is num && value.isFinite) {
          rows.write('<c r="$ref" s="$style"><v>$value</v></c>');
        } else {
          rows.write(
            '<c r="$ref" s="$style" t="inlineStr"><is><t xml:space="preserve">${xml(value.toString())}</t></is></c>',
          );
        }
      }
      rows.write('</row>');
      if (merge) merges.add('A$rowNumber:$lastColumn$rowNumber');
    }

    row([('NIVORA', 2)], height: 20, merge: true);
    row([(report.kind.title, 1)], height: 32, merge: true);
    if (report.businessName?.trim().isNotEmpty == true) {
      row([('Usaha', 3), (report.businessName!, 4)]);
    }
    row([('Periode', 3), (ReportFormat.month(report.month), 4)]);
    if (report.storeFilter != null) {
      row([('Toko', 3), (report.storeFilter!, 4)]);
    }
    if (report.productFilter != null) {
      row([('Produk', 3), (report.productFilter!, 4)]);
    }
    row([], height: 8);
    row([('Ringkasan', 2)], height: 20, merge: true);
    for (final item in table.summary) {
      final value = item.$2;
      final style = value is num
          ? (ReportFormat.isMoney(item.$1, report.kind)
                ? 7
                : (value % 1 == 0 ? 6 : 15))
          : 4;
      row([(item.$1, 5), (value, style)], height: 19);
    }
    row([], height: 9);
    final headerRow = rowNumber + 1;
    row([for (final heading in table.headings) (heading, 8)], height: 27);
    for (var i = 0; i < table.rows.length; i++) {
      final values = table.rows[i];
      row(
        [
          for (var c = 0; c < values.length; c++)
            (
              values[c],
              values[c] is num
                  ? (ReportFormat.isMoney(table.headings[c], report.kind)
                        ? (i.isEven ? 13 : 14)
                        : ((values[c] as num) % 1 == 0
                              ? (i.isEven ? 11 : 12)
                              : (i.isEven ? 16 : 17)))
                  : (i.isEven ? 9 : 10),
            ),
        ],
        height: values.asMap().entries.fold<double>(21, (height, entry) {
          if (entry.value is! String) return height;
          final lines =
              (entry.value.toString().length / (widths[entry.key] * 0.9))
                  .ceil();
          final needed = lines * 15.0 + 6;
          return needed > height ? needed : height;
        }),
      );
    }
    final endRow = rowNumber;
    final range = 'A$headerRow:$lastColumn$endRow';
    final hasBars =
        table.rows.isNotEmpty &&
        (report.kind == ReportKind.salesStores ||
            report.kind == ReportKind.salesProducts ||
            report.kind == ReportKind.lowStores ||
            report.kind == ReportKind.topStores);
    final sheet =
        '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
<sheetPr><pageSetUpPr fitToPage="1"/></sheetPr>
<dimension ref="A1:$lastColumn$endRow"/>
<sheetViews><sheetView showGridLines="0" workbookViewId="0"><pane ySplit="$headerRow" topLeftCell="A${headerRow + 1}" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>
<sheetFormatPr defaultRowHeight="17"/>
<cols>${[for (var c = 0; c < width; c++) '<col min="${c + 1}" max="${c + 1}" width="${widths[c]}" customWidth="1"/>'].join()}</cols>
<sheetData>$rows</sheetData>
<autoFilter ref="$range"/>
<mergeCells count="${merges.length}">${merges.map((r) => '<mergeCell ref="$r"/>').join()}</mergeCells>
${hasBars ? '<conditionalFormatting sqref="B${headerRow + 1}:B$endRow"><cfRule type="dataBar" priority="1"><dataBar><cfvo type="min"/><cfvo type="max"/><color rgb="FFB7E6C1"/></dataBar></cfRule></conditionalFormatting>' : ''}
<pageMargins left="0.35" right="0.35" top="0.6" bottom="0.6" header="0.25" footer="0.25"/>
<pageSetup orientation="${width > 4 ? 'landscape' : 'portrait'}" paperSize="9" fitToWidth="1" fitToHeight="0"/>
<headerFooter><oddFooter>&amp;L&amp;8NIVORA&amp;R&amp;8Halaman &amp;P / &amp;N</oddFooter></headerFooter>
</worksheet>''';
    final files = <String, String>{
      '[Content_Types].xml':
          '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
<Default Extension="xml" ContentType="application/xml"/>
<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
</Types>''',
      '_rels/.rels': '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>''',
      'xl/workbook.xml':
          '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
<bookViews><workbookView/></bookViews><sheets><sheet name="Laporan" sheetId="1" r:id="rId1"/></sheets>
</workbook>''',
      'xl/_rels/workbook.xml.rels':
          '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>''',
      'xl/styles.xml': _styles,
      'xl/worksheets/sheet1.xml': sheet,
    };
    final archive = Archive();
    for (final entry in files.entries) {
      final bytes = utf8.encode(entry.value);
      archive.addFile(ArchiveFile(entry.key, bytes.length, bytes));
    }
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  static final String _styles = _makeStyles();
  static String _makeStyles() {
    String font({required String color, int size = 11, bool bold = false}) =>
        '<font>${bold ? '<b/>' : ''}<sz val="$size"/><color rgb="$color"/><name val="Calibri"/><family val="2"/></font>';
    String fill(String color) =>
        '<fill><patternFill patternType="solid"><fgColor rgb="$color"/><bgColor indexed="64"/></patternFill></fill>';
    String xf(
      int font,
      int fill,
      int border, {
      int format = 0,
      String align = 'left',
      bool wrap = false,
    }) =>
        '<xf numFmtId="$format" fontId="$font" fillId="$fill" borderId="$border" xfId="0" '
        'applyFont="1" applyFill="1" applyBorder="1" applyNumberFormat="1" applyAlignment="1">'
        '<alignment horizontal="$align" vertical="center" wrapText="${wrap ? 1 : 0}"/></xf>';
    final fonts = [
      font(color: 'FF18392A'),
      font(color: 'FFFFFFFF', size: 17, bold: true),
      font(color: 'FF087E32', size: 12, bold: true),
      font(color: 'FF52675C', size: 10),
      font(color: 'FF18392A', bold: true),
      font(color: 'FFFFFFFF', bold: true),
    ].join();
    final fills =
        '<fill><patternFill patternType="none"/></fill>'
        '<fill><patternFill patternType="gray125"/></fill>'
        '${fill('FF087E32')}${fill('FFEDF7EF')}${fill('FFF4F8F5')}';
    final formats = [
      xf(0, 0, 0),
      xf(1, 2, 0),
      xf(2, 0, 0),
      xf(3, 0, 0),
      xf(4, 0, 0, wrap: true),
      xf(4, 3, 0),
      xf(4, 3, 0, format: 164, align: 'right'),
      xf(4, 3, 0, format: 165, align: 'right'),
      xf(5, 2, 0),
      xf(0, 0, 1, wrap: true),
      xf(0, 4, 1, wrap: true),
      xf(0, 0, 1, format: 164, align: 'right'),
      xf(0, 4, 1, format: 164, align: 'right'),
      xf(4, 0, 1, format: 165, align: 'right'),
      xf(4, 4, 1, format: 165, align: 'right'),
      xf(4, 3, 0, format: 166, align: 'right'),
      xf(0, 0, 1, format: 166, align: 'right'),
      xf(0, 4, 1, format: 166, align: 'right'),
    ].join();
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
<numFmts count="3"><numFmt numFmtId="164" formatCode="#,##0"/><numFmt numFmtId="165" formatCode="&quot;Rp&quot; #,##0"/><numFmt numFmtId="166" formatCode="#,##0.00"/></numFmts>
<fonts count="6">$fonts</fonts><fills count="5">$fills</fills>
<borders count="2"><border><left/><right/><top/><bottom/><diagonal/></border>
<border><left/><right/><top/><bottom style="thin"><color rgb="FFDCE8DF"/></bottom><diagonal/></border></borders>
<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
<cellXfs count="18">$formats</cellXfs>
<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
</styleSheet>''';
  }
}
