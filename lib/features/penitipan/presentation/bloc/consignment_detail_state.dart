import '../../domain/entities/consignment.dart';

class ConsignmentDetailState {
  final bool loading;
  final bool busy;
  final ConsignmentDetail? detail;
  final ConsignmentReceipt? receipt;
  final String? error;
  final bool voided;

  const ConsignmentDetailState({
    this.loading = false,
    this.busy = false,
    this.detail,
    this.receipt,
    this.error,
    this.voided = false,
  });

  ConsignmentDetailState copyWith({
    bool? loading,
    bool? busy,
    ConsignmentDetail? detail,
    ConsignmentReceipt? receipt,
    bool clearReceipt = false,
    String? error,
    bool? voided,
  }) => ConsignmentDetailState(
    loading: loading ?? this.loading,
    busy: busy ?? this.busy,
    detail: detail ?? this.detail,
    receipt: clearReceipt ? null : receipt ?? this.receipt,
    error: error,
    voided: voided ?? this.voided,
  );
}
