import '../../domain/entities/report.dart';
import '../../domain/repositories/report_files.dart';

sealed class ReportsEvent {
  const ReportsEvent();
}

final class ReportOpened extends ReportsEvent {
  final ReportKind? kind;
  final String month;
  const ReportOpened(this.kind, this.month);
}

final class ReportMonthChanged extends ReportsEvent {
  final String month;
  const ReportMonthChanged(this.month);
}

final class ReportFiltersChanged extends ReportsEvent {
  final String? storeId, productId;
  const ReportFiltersChanged(this.storeId, this.productId);
}

final class ReportOptionsRequested extends ReportsEvent {
  const ReportOptionsRequested();
}

final class ReportExportRequested extends ReportsEvent {
  final ReportFileFormat format;
  const ReportExportRequested(this.format);
}

final class ReportRetried extends ReportsEvent {
  const ReportRetried();
}
