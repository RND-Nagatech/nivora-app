import '../domain/inspection.dart';

sealed class InspectionFormEvent {
  const InspectionFormEvent();
}

final class InspectionFormOpened extends InspectionFormEvent {
  final String id;
  const InspectionFormOpened(this.id);
}

final class InspectionAllocationChanged extends InspectionFormEvent {
  final InspectionAllocation allocation;
  const InspectionAllocationChanged(this.allocation);
}

final class InspectionConfirmed extends InspectionFormEvent {
  const InspectionConfirmed();
}
