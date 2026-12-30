enum SetupStep { workspace, product, store, consignment }

class SetupGuide {
  final bool seen;
  final Set<SetupStep> completed;
  const SetupGuide({required this.seen, required this.completed});
  int get remaining => SetupStep.values.length - completed.length;
  bool canStart(SetupStep step) => switch (step) {
    SetupStep.workspace => true,
    SetupStep.product ||
    SetupStep.store => completed.contains(SetupStep.workspace),
    SetupStep.consignment => completed.containsAll({
      SetupStep.workspace,
      SetupStep.product,
      SetupStep.store,
    }),
  };
}

abstract class SetupGuideRepository {
  Future<SetupGuide> current();
  Future<void> acknowledge();
  Future<void> createWorkspace(String name);
}
