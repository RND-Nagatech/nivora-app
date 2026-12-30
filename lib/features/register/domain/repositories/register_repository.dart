import '../value_objects/register_input.dart';

abstract interface class RegisterRepository {
  Future<void> register(RegisterInput input);
}
