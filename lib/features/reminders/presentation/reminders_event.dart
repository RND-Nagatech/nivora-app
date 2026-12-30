sealed class RemindersEvent {
  const RemindersEvent();
}

final class RemindersRequested extends RemindersEvent {
  const RemindersRequested();
}

final class RemindersTypeChanged extends RemindersEvent {
  final String type;
  const RemindersTypeChanged(this.type);
}
