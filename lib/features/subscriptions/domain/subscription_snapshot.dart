class SubscriptionPlan {
  final String key, name;
  final int monthlyPrice, annualPrice;
  final Map<String, dynamic> limits;
  final List<String> features;
  const SubscriptionPlan({
    required this.key,
    required this.name,
    required this.monthlyPrice,
    required this.annualPrice,
    required this.limits,
    required this.features,
  });
}

class SubscriptionSnapshot {
  final bool workspaceReady, checkoutAvailable, allowed;
  final String? planKey, planName, status, billingCycle;
  final DateTime? endsAt;
  final int daysRemaining;
  final List<SubscriptionPlan> plans;
  final List<SubscriptionInvoice> invoices;
  const SubscriptionSnapshot({
    required this.workspaceReady,
    required this.checkoutAvailable,
    required this.allowed,
    required this.plans,
    required this.invoices,
    this.planKey,
    this.planName,
    this.status,
    this.billingCycle,
    this.endsAt,
    this.daysRemaining = 0,
  });
}

class SubscriptionInvoice {
  final String id, number, status;
  final int amount;
  final String? paymentUrl;
  const SubscriptionInvoice({
    required this.id,
    required this.number,
    required this.status,
    required this.amount,
    this.paymentUrl,
  });
}

abstract interface class SubscriptionsRepository {
  Future<SubscriptionSnapshot> current();
  Future<SubscriptionSnapshot> sync();
  Future<SubscriptionInvoice> checkout(String plan, String cycle, String key);
}
