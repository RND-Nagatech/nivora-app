import '../domain/subscription_snapshot.dart';

enum SubscriptionsStatus { initial, loading, ready, failure }

class SubscriptionsState {
  final SubscriptionsStatus status;
  final SubscriptionSnapshot? snapshot;
  final String? error;
  final bool busy;
  final SubscriptionInvoice? createdInvoice;
  const SubscriptionsState({
    this.status = SubscriptionsStatus.initial,
    this.snapshot,
    this.error,
    this.busy = false,
    this.createdInvoice,
  });
}
