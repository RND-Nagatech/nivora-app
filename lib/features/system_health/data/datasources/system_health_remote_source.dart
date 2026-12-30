import '../../../../shared/network/api_client.dart';
import '../../../../utils/constants.dart';

class SystemHealthRemoteSource {
  final ApiClient _api;
  const SystemHealthRemoteSource(this._api);
  Future<Object?> checkReadiness() =>
      _api.get(ApiConstants.healthReady, authenticated: false);
}
