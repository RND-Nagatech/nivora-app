sealed class ChangePasswordEvent {
  const ChangePasswordEvent();
}

class ChangePasswordSubmitted extends ChangePasswordEvent {
  final String current, next, confirmation;
  const ChangePasswordSubmitted(this.current, this.next, this.confirmation);
}
