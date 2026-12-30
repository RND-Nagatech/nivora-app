sealed class AccountDeletionEvent {
  const AccountDeletionEvent();
}

final class AccountDeletionSubmitted extends AccountDeletionEvent {
  final String password;
  const AccountDeletionSubmitted(this.password);
}
