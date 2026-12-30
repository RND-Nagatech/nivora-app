import '../repositories/register_repository.dart';
import '../value_objects/register_input.dart';

class SubmitRegistration {
  final RegisterRepository repository;
  const SubmitRegistration(this.repository);
  Future<void> call(RegisterInput input) => repository.register(input);
}
