import '../../../../shared/network/api_client.dart';
import '../../../../utils/constants.dart';

class LoginRemoteSource {
  final ApiClient _api;
  const LoginRemoteSource(this._api);
  Future<Object?> login({
    required String identifier,
    required String password,
    required bool rememberMe,
    required String installationId,
  }) => _api.post(
    ApiConstants.login,
    data: {
      'identifier': identifier,
      'password': password,
      'rememberMe': rememberMe,
      'installationId': installationId,
    },
    authenticated: false,
  );
  Future<Object?> me() => _api.get(ApiConstants.me);
  Future<Object?> refresh(String token) => _api.post(
    ApiConstants.refresh,
    data: {'refreshToken': token},
    authenticated: false,
  );
  Future<void> logout(String token) async {
    await _api.post(
      ApiConstants.logout,
      data: {'refreshToken': token},
      authenticated: false,
    );
  }
}
