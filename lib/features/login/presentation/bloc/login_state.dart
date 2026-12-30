import '../../domain/entities/login_entry.dart';

enum LoginStatus { idle, restoring, submitting, ready, signingOut, failure }

class LoginState {
  final LoginStatus status;
  final bool obscurePassword;
  final bool rememberMe;
  final String? rememberedIdentifier;
  final String? error;
  final LoginEntry? entry;

  const LoginState({
    this.status = LoginStatus.idle,
    this.obscurePassword = true,
    this.rememberMe = true,
    this.rememberedIdentifier,
    this.error,
    this.entry,
  });

  bool get busy =>
      status == LoginStatus.submitting ||
      status == LoginStatus.restoring ||
      status == LoginStatus.ready ||
      status == LoginStatus.signingOut;
  bool get authenticated =>
      entry != null &&
      (status == LoginStatus.ready || status == LoginStatus.signingOut);

  LoginState copyWith({
    LoginStatus? status,
    bool? obscurePassword,
    bool? rememberMe,
    String? rememberedIdentifier,
    String? error,
    LoginEntry? entry,
    bool clearError = false,
  }) => LoginState(
    status: status ?? this.status,
    obscurePassword: obscurePassword ?? this.obscurePassword,
    rememberMe: rememberMe ?? this.rememberMe,
    rememberedIdentifier: rememberedIdentifier ?? this.rememberedIdentifier,
    error: clearError ? null : error ?? this.error,
    entry: entry ?? this.entry,
  );
}
