import '../domain/store_payment.dart';

enum StorePaymentsStatus { initial, loading, ready, saving, success, failure }

class StorePaymentsState {
  final StorePaymentsStatus status;
  final StoreSettlementPage? list;
  final StoreSettlement? detail;
  final String? error;
  final bool locked;
  const StorePaymentsState({
    this.status = StorePaymentsStatus.initial,
    this.list,
    this.detail,
    this.error,
    this.locked = false,
  });
}
