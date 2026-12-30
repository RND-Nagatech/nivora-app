import '../domain/inspection.dart';

enum InspectionFormStatus { loading, ready, saving, failure, success }

class InspectionFormState {
  final InspectionFormStatus status;
  final InspectionBatch? batch;
  final InspectionAllocation allocation;
  final bool locked;
  final String? error, savedId;
  const InspectionFormState({
    this.status = InspectionFormStatus.loading,
    this.batch,
    this.allocation = const InspectionAllocation(),
    this.locked = false,
    this.error,
    this.savedId,
  });
  InspectionFormState copyWith({
    InspectionFormStatus? status,
    InspectionBatch? batch,
    InspectionAllocation? allocation,
    bool? locked,
    String? error,
    String? savedId,
  }) => InspectionFormState(
    status: status ?? this.status,
    batch: batch ?? this.batch,
    allocation: allocation ?? this.allocation,
    locked: locked ?? this.locked,
    error: error,
    savedId: savedId,
  );
}
