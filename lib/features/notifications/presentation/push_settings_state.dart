class PushSettingsState {
  final bool enabled;
  final bool available;
  final bool busy;
  final String? error;
  const PushSettingsState({
    this.enabled = false,
    this.available = false,
    this.busy = true,
    this.error,
  });
}
