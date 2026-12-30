import '../domain/inspection.dart';

enum InspectionsStatus { initial, loading, ready, failure }

class InspectionsState {
  final InspectionsStatus status;
  final InspectionQuery query;
  final InspectionPageData data;
  final bool loadingMore;
  final String? receivingId, error, notice;
  const InspectionsState({
    this.status = InspectionsStatus.initial,
    this.query = const InspectionQuery(view: InspectionListView.stores),
    this.data = const InspectionPageData(),
    this.loadingMore = false,
    this.receivingId,
    this.error,
    this.notice,
  });
  InspectionsState copyWith({
    InspectionsStatus? status,
    InspectionQuery? query,
    InspectionPageData? data,
    bool? loadingMore,
    String? receivingId,
    String? error,
    String? notice,
  }) => InspectionsState(
    status: status ?? this.status,
    query: query ?? this.query,
    data: data ?? this.data,
    loadingMore: loadingMore ?? this.loadingMore,
    receivingId: receivingId,
    error: error,
    notice: notice,
  );
}
