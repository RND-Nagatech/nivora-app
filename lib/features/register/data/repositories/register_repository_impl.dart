import '../../../../shared/errors/app_failure.dart';
import '../../domain/repositories/register_repository.dart';
import '../../domain/value_objects/register_input.dart';
import '../datasources/register_remote_source.dart';

class RegisterRepositoryImpl implements RegisterRepository {
  final RegisterRemoteSource source;
  const RegisterRepositoryImpl(this.source);
  @override
  Future<void> register(RegisterInput input) async {
    final response = await source.register(input);
    final user = response is Map ? response['user'] : null;
    if (user is! Map || user['_id'] is! String || user['email'] is! String) {
      throw const AppFailure(
        'Respons pendaftaran tidak sesuai. Coba masuk sebelum mendaftar ulang.',
        code: 'INVALID_RESPONSE',
      );
    }
  }
}
