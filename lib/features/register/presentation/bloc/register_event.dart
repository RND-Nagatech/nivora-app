import '../../domain/value_objects/register_input.dart';

sealed class RegisterEvent {
  const RegisterEvent();
}

final class RegisterSubmitted extends RegisterEvent {
  final RegisterInput input;
  const RegisterSubmitted(this.input);
}

final class RegisterEdited extends RegisterEvent {
  const RegisterEdited();
}
