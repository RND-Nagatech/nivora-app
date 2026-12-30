sealed class LoginEvent {
  const LoginEvent();
}

final class LoginStarted extends LoginEvent {
  const LoginStarted();
}

final class LoginInputEdited extends LoginEvent {
  const LoginInputEdited();
}

final class LoginPasswordVisibilityToggled extends LoginEvent {
  const LoginPasswordVisibilityToggled();
}

final class LoginRememberMeChanged extends LoginEvent {
  final bool value;
  const LoginRememberMeChanged(this.value);
}

final class LoginSubmitted extends LoginEvent {
  final String identifier;
  final String password;
  const LoginSubmitted({required this.identifier, required this.password});
}

final class LoginLogoutRequested extends LoginEvent {
  const LoginLogoutRequested();
}

final class LoginAccountDeleted extends LoginEvent {
  const LoginAccountDeleted();
}

final class LoginCredentialsChanged extends LoginEvent {
  const LoginCredentialsChanged();
}
