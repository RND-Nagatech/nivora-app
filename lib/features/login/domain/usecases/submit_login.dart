import '../../../../shared/errors/app_failure.dart';
import '../entities/login_entry.dart';
import '../repositories/login_repository.dart';
import '../value_objects/login_input.dart';

class SubmitLogin {
  final LoginRepository _repository;
  const SubmitLogin(this._repository);

  Future<LoginEntry> call(LoginInput input) async {
    final error =
        LoginInput.identifierError(input.identifier) ??
        LoginInput.passwordError(input.password);
    if (error != null) {
      throw AppFailure(error, code: 'VALIDATION_ERROR');
    }
    return _repository.login(input.normalized());
  }
}
