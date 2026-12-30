import '../entities/login_entry.dart';
import '../value_objects/login_input.dart';

abstract interface class LoginRepository {
  Future<LoginEntry> login(LoginInput input);
  Future<LoginEntry?> restore();
  Future<void> prepareForLogin();
  Future<void> logout();
  Future<void> clearDeletedAccount();
  Future<RememberedLogin?> readRememberedLogin();
  Future<void> forgetRememberedLogin();
  Future<void> forgetRememberedPassword();
}
