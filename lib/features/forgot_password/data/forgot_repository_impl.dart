import '../../../../shared/errors/app_failure.dart';
import '../../../../shared/network/api_client.dart';
import '../../../../utils/constants.dart';
import '../domain/forgot_repository.dart';

class ForgotRepositoryImpl implements ForgotRepository {
  final ApiClient api;
  const ForgotRepositoryImpl(this.api);
  @override
  Future<int> sendCode(String email) async {
    final result = await api.post(
      ApiConstants.forgotPassword,
      authenticated: false,
      data: {'email': email},
    );
    if (result is! Map ||
        result['accepted'] != true ||
        result['resendAfterSeconds'] is! int) {
      throw const AppFailure(
        'Respons pengiriman kode tidak valid.',
        code: 'INVALID_RESPONSE',
      );
    }
    return result['resendAfterSeconds'] as int;
  }

  @override
  Future<String> verifyCode(String email, String otp) async {
    final result = await api.post(
      ApiConstants.verifyResetOtp,
      authenticated: false,
      data: {'email': email, 'otp': otp},
    );
    final token = result is Map ? result['resetToken'] : null;
    if (token is! String || !RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(token)) {
      throw const AppFailure(
        'Respons verifikasi tidak valid.',
        code: 'INVALID_RESPONSE',
      );
    }
    return token;
  }

  @override
  Future<void> resetPassword(
    String token,
    String password,
    String confirmation,
  ) async {
    await api.post(
      ApiConstants.resetPassword,
      authenticated: false,
      data: {
        'resetToken': token,
        'newPassword': password,
        'passwordConfirmation': confirmation,
      },
    );
  }
}
