import '../../domain/entities/report.dart';

enum ReportStatus { initial, loading, ready, failure }

class ReportsState {
  final ReportKind? kind;
  final String month;
  final String? storeId, productId, error, notice;
  final ReportStatus status, optionsStatus;
  final Report? report;
  final ReportOptions? options;
  final bool exporting;
  final int noticeId;
  const ReportsState({
    this.kind,
    this.month = '',
    this.storeId,
    this.productId,
    this.status = ReportStatus.initial,
    this.optionsStatus = ReportStatus.initial,
    this.report,
    this.options,
    this.error,
    this.notice,
    this.exporting = false,
    this.noticeId = 0,
  });

  ReportsState copy({
    String? month,
    String? storeId,
    String? productId,
    bool clearFilters = false,
    ReportStatus? status,
    ReportStatus? optionsStatus,
    Report? report,
    bool clearReport = false,
    ReportOptions? options,
    String? error,
    bool clearError = false,
    bool? exporting,
    String? notice,
    int? noticeId,
  }) => ReportsState(
    kind: kind,
    month: month ?? this.month,
    storeId: clearFilters ? storeId : storeId ?? this.storeId,
    productId: clearFilters ? productId : productId ?? this.productId,
    status: status ?? this.status,
    optionsStatus: optionsStatus ?? this.optionsStatus,
    report: clearReport ? null : report ?? this.report,
    options: options ?? this.options,
    error: clearError ? null : error ?? this.error,
    exporting: exporting ?? this.exporting,
    notice: notice ?? this.notice,
    noticeId: noticeId ?? this.noticeId,
  );
}
