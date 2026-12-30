sealed class SubscriptionsEvent {
  const SubscriptionsEvent();
}

final class SubscriptionRequested extends SubscriptionsEvent {
  final bool sync;
  const SubscriptionRequested({this.sync = false});
}

final class SubscriptionCheckoutRequested extends SubscriptionsEvent {
  final String plan, cycle;
  const SubscriptionCheckoutRequested(this.plan, this.cycle);
}
