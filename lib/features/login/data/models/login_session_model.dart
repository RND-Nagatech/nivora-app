import '../../../../shared/errors/app_failure.dart';
import '../../../../shared/network/token_store.dart';
import '../../domain/entities/login_entry.dart';

class LoginSessionModel {
  final LoginUser user;
  final SessionTokens tokens;
  final String? sessionNotice;
  const LoginSessionModel(this.user, this.tokens, {this.sessionNotice});

  static LoginUser parseUser(Object? value) {
    if (value is Map && value['user'] is Map) {
      final user = value['user'] as Map;
      if (user['_id'] is String &&
          RegExp(r'^USR-[0-9]{6,}$').hasMatch(user['_id'] as String) &&
          user['name'] is String &&
          (user['name'] as String).trim().isNotEmpty &&
          user['email'] is String &&
          (user['email'] as String).contains('@')) {
        return LoginUser(
          id: user['_id'] as String,
          name: user['name'] as String,
          email: user['email'] as String,
        );
      }
    }
    throw const AppFailure(
      'Format akun dari layanan tidak sesuai.',
      code: 'INVALID_RESPONSE',
    );
  }

  factory LoginSessionModel.fromJson(Object? value) {
    final user = parseUser(value);
    if (value is Map &&
        value['accessToken'] is String &&
        value['refreshToken'] is String &&
        RegExp(
          r'^[A-Za-z0-9_-]{43}$',
        ).hasMatch(value['accessToken'] as String) &&
        RegExp(
          r'^[A-Za-z0-9_-]{43}$',
        ).hasMatch(value['refreshToken'] as String) &&
        value['accessExpiresAt'] is String &&
        DateTime.tryParse(value['accessExpiresAt'] as String) != null &&
        value['expiresAt'] is String &&
        DateTime.tryParse(value['expiresAt'] as String) != null) {
      return LoginSessionModel(
        user,
        SessionTokens(
          accessToken: value['accessToken'] as String,
          refreshToken: value['refreshToken'] as String,
        ),
        sessionNotice:
            value['sessionNotice'] is String &&
                (value['sessionNotice'] as String).isNotEmpty
            ? value['sessionNotice'] as String
            : null,
      );
    }
    throw const AppFailure(
      'Format sesi dari layanan tidak sesuai.',
      code: 'INVALID_RESPONSE',
    );
  }
  LoginEntry toEntity({String? notice}) =>
      LoginEntry(user: user, preferenceNotice: notice ?? sessionNotice);
}
