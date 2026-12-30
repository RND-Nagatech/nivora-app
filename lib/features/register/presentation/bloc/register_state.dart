enum RegisterStatus { idle, submitting, success, failure }

class RegisterState {
  final RegisterStatus status;
  final String? error;
  const RegisterState({this.status = RegisterStatus.idle, this.error});
  bool get busy => status == RegisterStatus.submitting;
}
