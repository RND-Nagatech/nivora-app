enum ChangePasswordStatus { idle, submitting, success, failure }

class ChangePasswordState {
  final ChangePasswordStatus status;
  final String? error;
  const ChangePasswordState({
    this.status = ChangePasswordStatus.idle,
    this.error,
  });
}
