import '../../domain/entities/consignment.dart';

enum ConsignmentsStatus { initial, loading, ready, failure }

class ConsignmentsState {
  final ConsignmentsStatus status;
  final bool workspaceReady;
  final List<Consignment> items;
  final int total;
  final ConsignmentSummary summary;
  final String selectedStatus;
  final String? error;
  final List<String> selectedStoreIds;
  final List<String> selectedProductIds;
  final DateTime? fromDate;
  final DateTime? toDate;
  final String search;
  final ConsignmentOptions? options;
  final bool optionsLoading;
  final bool submitting;
  final bool? submitted;
  final bool? submittedConfirmed;
  final String? createdStoreId;
  final String? submittedId;
  final int page;
  final bool loadingMore;

  const ConsignmentsState({
    this.status = ConsignmentsStatus.initial,
    this.workspaceReady = false,
    this.items = const [],
    this.total = 0,
    this.summary = const ConsignmentSummary(
      totalConsignments: 0,
      totalQty: 0,
      totalValue: 0,
    ),
    this.selectedStatus = 'all',
    this.error,
    this.selectedStoreIds = const [],
    this.selectedProductIds = const [],
    this.fromDate,
    this.toDate,
    this.search = '',
    this.options,
    this.optionsLoading = false,
    this.submitting = false,
    this.submitted,
    this.submittedConfirmed,
    this.createdStoreId,
    this.submittedId,
    this.page = 1,
    this.loadingMore = false,
  });

  ConsignmentsState copyWith({
    ConsignmentsStatus? status,
    bool? workspaceReady,
    List<Consignment>? items,
    int? total,
    ConsignmentSummary? summary,
    String? selectedStatus,
    String? error,
    List<String>? selectedStoreIds,
    List<String>? selectedProductIds,
    DateTime? fromDate,
    bool clearFromDate = false,
    DateTime? toDate,
    bool clearToDate = false,
    String? search,
    ConsignmentOptions? options,
    bool? optionsLoading,
    bool? submitting,
    bool? submitted,
    bool clearSubmitted = false,
    bool? submittedConfirmed,
    bool clearSubmittedConfirmed = false,
    String? createdStoreId,
    bool clearCreatedStore = false,
    String? submittedId,
    int? page,
    bool? loadingMore,
  }) => ConsignmentsState(
    status: status ?? this.status,
    workspaceReady: workspaceReady ?? this.workspaceReady,
    items: items ?? this.items,
    total: total ?? this.total,
    summary: summary ?? this.summary,
    selectedStatus: selectedStatus ?? this.selectedStatus,
    error: error,
    selectedStoreIds: selectedStoreIds ?? this.selectedStoreIds,
    selectedProductIds: selectedProductIds ?? this.selectedProductIds,
    fromDate: clearFromDate ? null : fromDate ?? this.fromDate,
    toDate: clearToDate ? null : toDate ?? this.toDate,
    search: search ?? this.search,
    options: options ?? this.options,
    optionsLoading: optionsLoading ?? this.optionsLoading,
    submitting: submitting ?? this.submitting,
    submitted: clearSubmitted ? null : submitted ?? this.submitted,
    submittedConfirmed: clearSubmittedConfirmed
        ? null
        : submittedConfirmed ?? this.submittedConfirmed,
    createdStoreId: clearCreatedStore
        ? null
        : createdStoreId ?? this.createdStoreId,
    submittedId: clearSubmitted ? null : submittedId ?? this.submittedId,
    page: page ?? this.page,
    loadingMore: loadingMore ?? this.loadingMore,
  );
}
