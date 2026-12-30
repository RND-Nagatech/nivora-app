import '../../../../shared/network/api_client.dart';
import '../../../../utils/constants.dart';
import '../../../../utils/legal_version.dart';
import '../../domain/value_objects/register_input.dart';
import '../../../login/domain/value_objects/login_input.dart';

class RegisterRemoteSource {
  final ApiClient api;
  const RegisterRemoteSource(this.api);
  Future<Object?> register(RegisterInput input) => api.post(
    ApiConstants.register,
    authenticated: false,
    data: {
      'name': input.name.trim(),
      'email': input.email.trim().toLowerCase(),
      'phone':
          LoginInput.normalizePhone(input.phone.trim()) ?? input.phone.trim(),
      'password': input.password,
      'passwordConfirmation': input.confirmation,
      'acceptedTerms': input.acceptedTerms,
      'termsVersion': legalVersion,
    },
  );
}
