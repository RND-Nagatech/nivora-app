enum AccountDeletionStatus { idle, submitting, success, failure }

class AccountDeletionState {
  final AccountDeletionStatus status;
  final String? error;
  const AccountDeletionState({
    this.status = AccountDeletionStatus.idle,
    this.error,
  });
}
