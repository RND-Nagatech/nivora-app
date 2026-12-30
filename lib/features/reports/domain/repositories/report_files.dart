import '../entities/report.dart';

enum ReportFileFormat { pdf, excel }

abstract interface class ReportFiles {
  Future<bool> save(Report report, ReportFileFormat format);
}
