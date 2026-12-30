sealed class PushSettingsEvent {
  const PushSettingsEvent();
}

final class PushSettingsLoaded extends PushSettingsEvent {
  const PushSettingsLoaded();
}

final class PushSettingsChanged extends PushSettingsEvent {
  final bool enabled;
  const PushSettingsChanged(this.enabled);
}
