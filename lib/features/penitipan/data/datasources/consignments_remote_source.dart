import '../../../../shared/network/api_client.dart';
import '../../../../utils/constants.dart';

class ConsignmentsRemoteSource {
  final ApiClient api;
  const ConsignmentsRemoteSource(this.api);

  Future<Object?> list({
    required String status,
    List<String> storeIds = const [],
    List<String> productIds = const [],
    DateTime? fromDate,
    DateTime? toDate,
    String search = '',
    int page = 1,
  }) => api.get(
    ApiConstants.consignments,
    query: {
      'status': status,
      'page': page,
      'limit': 50,
      'storeIds': ?(storeIds.isEmpty ? null : storeIds.join(',')),
      'productIds': ?(productIds.isEmpty ? null : productIds.join(',')),
      'fromDate': ?_dateOnly(fromDate),
      'toDate': ?_dateOnly(toDate),
      if (search.trim().isNotEmpty) 'search': search.trim(),
    },
  );

  Future<Object?> options({String? storeId, DateTime? asOf}) => api.get(
    ApiConstants.consignmentOptions,
    query: {'storeId': ?storeId, 'asOf': ?asOf?.toIso8601String()},
  );

  Future<Object?> create(Map<String, Object?> body, String operationKey) =>
      api.post(
        ApiConstants.consignments,
        data: body,
        idempotencyKey: operationKey,
      );

  Future<Object?> confirm(String id, String operationKey) => api.post(
    '${ApiConstants.consignments}/${Uri.encodeComponent(id)}/confirm',
    idempotencyKey: operationKey,
  );

  Future<Object?> get(String id) =>
      api.get('${ApiConstants.consignments}/${Uri.encodeComponent(id)}');

  Future<Object?> updateDraft(String id, Map<String, Object?> body) =>
      api.patch(
        '${ApiConstants.consignments}/${Uri.encodeComponent(id)}',
        data: body,
      );

  Future<Object?> voidConsignment(String id, String reason, String? notes) =>
      api.post(
        '${ApiConstants.consignments}/${Uri.encodeComponent(id)}/void',
        data: {
          'reason': reason,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );

  Future<Object?> receipt(String id) => api.get(
    '${ApiConstants.consignments}/${Uri.encodeComponent(id)}/receipt',
  );

  Future<List<int>> workspaceLogo() =>
      api.getBytes('${ApiConstants.workspaces}/current/logo');

  Future<Object?> createStore(String name) =>
      api.post(ApiConstants.stores, data: {'name': name});

  Future<List<int>> photo(String productId) => api.getBytes(
    '${ApiConstants.products}/${Uri.encodeComponent(productId)}/photo',
  );

  static String? _dateOnly(DateTime? value) => value == null
      ? null
      : DateTime.utc(value.year, value.month, value.day).toIso8601String();
}
