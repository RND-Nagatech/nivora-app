sealed class SetupGuideEvent {
  const SetupGuideEvent();
}

class SetupGuideRequested extends SetupGuideEvent {
  const SetupGuideRequested();
}

class SetupWorkspaceSubmitted extends SetupGuideEvent {
  final String name;
  const SetupWorkspaceSubmitted(this.name);
}
