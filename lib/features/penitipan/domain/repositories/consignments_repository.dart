import '../entities/consignment.dart';

abstract interface class ConsignmentsRepository {
  Future<ConsignmentListResult> list({
    String status = 'all',
    List<String> storeIds = const [],
    List<String> productIds = const [],
    DateTime? fromDate,
    DateTime? toDate,
    String search = '',
    int page = 1,
  });
  Future<ConsignmentOptions> options({String? storeId, DateTime? asOf});
  Future<String> create(
    ConsignmentInput input, {
    required bool confirm,
    required String operationKey,
  });
  Future<void> confirm(String id, {required String operationKey});
  Future<ConsignmentDetail> get(String id);
  Future<ConsignmentDetail> updateDraft(String id, ConsignmentInput input);
  Future<ConsignmentDetail> voidConsignment(
    String id,
    String reason,
    String? notes,
  );
  Future<ConsignmentReceipt> receipt(String id);
  Future<ConsignmentStoreOption> createStore(String name);
  Future<List<int>> photo(String productId);
}

class ConsignmentListResult {
  final bool workspaceReady;
  final List<Consignment> items;
  final int total;
  final int page;
  final int limit;
  final ConsignmentSummary summary;

  const ConsignmentListResult({
    required this.workspaceReady,
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
    required this.summary,
  });
}
