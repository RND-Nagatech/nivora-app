import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import '../../domain/entities/report.dart';
import '../../domain/entities/report_table.dart';
import '../../domain/repositories/report_files.dart';
import 'pdf_report_writer.dart';
import 'xlsx_report_writer.dart';

class LocalReportFiles implements ReportFiles {
  final Future<Uint8List?> Function() logoLoader;
  const LocalReportFiles({this.logoLoader = _noLogo});

  static Future<Uint8List?> _noLogo() async => null;

  @override
  Future<bool> save(Report report, ReportFileFormat format) async {
    final table = ReportTable.fromReport(report);
    final pdf = format == ReportFileFormat.pdf;
    final logo = pdf ? await logoLoader() : null;
    final bytes = pdf
        ? await const PdfReportWriter().generate(report, table, logo: logo)
        : const XlsxReportWriter().generate(report, table);
    final result = await FileSaver.instance.saveAs(
      name: 'NIVORA-${report.kind.key}-${report.month}',
      bytes: bytes,
      fileExtension: pdf ? 'pdf' : 'xlsx',
      mimeType: pdf ? MimeType.pdf : MimeType.microsoftExcel,
    );
    return result != null;
  }
}
