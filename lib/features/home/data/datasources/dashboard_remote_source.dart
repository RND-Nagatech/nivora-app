import '../../../../shared/network/api_client.dart';
import '../../../../utils/constants.dart';

class DashboardRemoteSource {
  final ApiClient api;
  const DashboardRemoteSource(this.api);
  Future<Object?> load(String month) =>
      api.get(ApiConstants.dashboard, query: {'month': month});
}
