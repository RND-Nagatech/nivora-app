import '../entities/report.dart';

abstract interface class ReportsRepository {
  Future<Report> load(
    ReportKind kind,
    String month, {
    String? storeId,
    String? productId,
  });
  Future<ReportOptions> options();
}
