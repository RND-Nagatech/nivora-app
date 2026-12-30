import '../../domain/entities/consignment.dart';

abstract class ConsignmentsEvent {
  const ConsignmentsEvent();
}

class ConsignmentsRequested extends ConsignmentsEvent {
  final String status;
  final List<String> storeIds;
  final List<String> productIds;
  final DateTime? fromDate;
  final DateTime? toDate;
  final String search;
  final bool clearPeriod;

  const ConsignmentsRequested({
    this.status = 'all',
    this.storeIds = const [],
    this.productIds = const [],
    this.fromDate,
    this.toDate,
    this.search = '',
    this.clearPeriod = false,
  });
}

class ConsignmentOptionsRequested extends ConsignmentsEvent {
  final String? storeId;
  final DateTime? asOf;
  const ConsignmentOptionsRequested({this.storeId, this.asOf});
}

class ConsignmentSubmitted extends ConsignmentsEvent {
  final ConsignmentInput input;
  final bool confirm;
  final String operationKey;
  final String? draftId;

  const ConsignmentSubmitted({
    required this.input,
    required this.confirm,
    required this.operationKey,
    this.draftId,
  });
}

class ConsignmentStoreCreated extends ConsignmentsEvent {
  final String name;
  const ConsignmentStoreCreated(this.name);
}

class ConsignmentsNextPageRequested extends ConsignmentsEvent {
  const ConsignmentsNextPageRequested();
}
