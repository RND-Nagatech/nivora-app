import '../domain/inspection.dart';

sealed class InspectionsEvent {
  const InspectionsEvent();
}

final class InspectionsRequested extends InspectionsEvent {
  final InspectionQuery query;
  const InspectionsRequested(this.query);
}

final class InspectionsMoreRequested extends InspectionsEvent {
  const InspectionsMoreRequested();
}

final class InspectionReturnReceived extends InspectionsEvent {
  final String id;
  final bool discard;
  final String? reason;
  const InspectionReturnReceived(this.id, {required this.discard, this.reason});
}
