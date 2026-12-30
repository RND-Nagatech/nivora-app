class LoginUser {
  final String id;
  final String name;
  final String email;
  const LoginUser({required this.id, required this.name, required this.email});
}

class LoginEntry {
  final LoginUser user;
  final String? preferenceNotice;
  const LoginEntry({required this.user, this.preferenceNotice});
}

class RememberedLogin {
  final String identifier;
  final String? password;
  const RememberedLogin(this.identifier, {this.password});
}
