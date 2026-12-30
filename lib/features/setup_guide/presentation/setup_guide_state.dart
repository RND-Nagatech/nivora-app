import '../domain/setup_guide.dart';

class SetupGuideState {
  final SetupGuide? guide;
  final bool loading;
  final bool saving;
  final bool workspaceCreated;
  final String? error;
  const SetupGuideState({
    this.guide,
    this.loading = false,
    this.saving = false,
    this.workspaceCreated = false,
    this.error,
  });
}
