abstract class ConsignmentDetailEvent {
  const ConsignmentDetailEvent();
}

class ConsignmentDetailRequested extends ConsignmentDetailEvent {
  final String id;
  const ConsignmentDetailRequested(this.id);
}

class ConsignmentVoidRequested extends ConsignmentDetailEvent {
  final String id;
  final String reason;
  final String? notes;
  const ConsignmentVoidRequested(this.id, this.reason, this.notes);
}

class ConsignmentReceiptRequested extends ConsignmentDetailEvent {
  final String id;
  const ConsignmentReceiptRequested(this.id);
}
