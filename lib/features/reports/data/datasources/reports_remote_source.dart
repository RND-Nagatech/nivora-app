import '../../../../shared/network/api_client.dart';
import '../../../../utils/constants.dart';
import '../../domain/entities/report.dart';

class ReportsRemoteSource {
  final ApiClient api;
  const ReportsRemoteSource(this.api);
  Future<Object?> load(
    ReportKind kind,
    String month, {
    String? storeId,
    String? productId,
  }) => api.get(
    '${ApiConstants.reportAnalytics}/${kind.key}',
    query: {'month': month, 'storeId': ?storeId, 'productId': ?productId},
  );
  Future<Object?> options() => api.get(ApiConstants.consignmentOptions);
}
