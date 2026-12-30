import '../domain/store_payment.dart';

sealed class StorePaymentsEvent {
  const StorePaymentsEvent();
}

class StorePaymentsListRequested extends StorePaymentsEvent {
  final String? month;
  final String status;
  final int page;
  const StorePaymentsListRequested({
    this.month,
    this.status = 'all',
    this.page = 1,
  });
}

class StorePaymentDetailRequested extends StorePaymentsEvent {
  final String id;
  const StorePaymentDetailRequested(this.id);
}

class StorePaymentSubmitted extends StorePaymentsEvent {
  final StorePaymentInput input;
  const StorePaymentSubmitted(this.input);
}
