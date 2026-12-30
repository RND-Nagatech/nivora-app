import '../entities/report.dart';
import '../repositories/reports_repository.dart';

class LoadReport {
  final ReportsRepository repository;
  const LoadReport(this.repository);
  Future<Report> call(
    ReportKind kind,
    String month, {
    String? storeId,
    String? productId,
  }) => repository.load(kind, month, storeId: storeId, productId: productId);
}
