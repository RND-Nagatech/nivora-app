import '../../../shared/network/api_client.dart';
import '../../../utils/constants.dart';
import '../domain/subscription_snapshot.dart';

class SubscriptionsRepositoryImpl implements SubscriptionsRepository {
  final ApiClient api;
  const SubscriptionsRepositoryImpl(this.api);
  Map<String, dynamic> _map(Object? value) =>
      Map<String, dynamic>.from(value as Map);
  SubscriptionInvoice _invoice(Object? value) {
    final row = _map(value);
    return SubscriptionInvoice(
      id: row['_id'] as String,
      number: row['invoiceNo'] as String,
      status: row['status'] as String,
      amount: (row['amount'] as num).toInt(),
      paymentUrl: row['paymentUrl'] as String?,
    );
  }

  SubscriptionSnapshot _snapshot(Object? value) {
    final data = _map(value);
    final sub = data['subscription'] == null
        ? null
        : _map(data['subscription']);
    return SubscriptionSnapshot(
      workspaceReady: data['workspaceReady'] == true,
      checkoutAvailable: data['checkoutAvailable'] == true,
      allowed: sub?['allowed'] == true,
      planKey: sub?['planKey'] as String?,
      planName: sub?['planName'] as String?,
      status: sub?['status'] as String?,
      billingCycle: sub?['billingCycle'] as String?,
      endsAt: DateTime.tryParse(sub?['currentPeriodEnd'] as String? ?? ''),
      daysRemaining: (sub?['daysRemaining'] as num?)?.toInt() ?? 0,
      plans: (data['plans'] as List).map((value) {
        final p = _map(value);
        return SubscriptionPlan(
          key: p['planKey'] as String,
          name: p['name'] as String,
          monthlyPrice: (p['monthlyPrice'] as num).toInt(),
          annualPrice: (p['annualPrice'] as num).toInt(),
          limits: _map(p['limits']),
          features: List<String>.from(p['entitlements'] as List),
        );
      }).toList(),
      invoices: (data['invoices'] as List).map(_invoice).toList(),
    );
  }

  @override
  Future<SubscriptionSnapshot> current() async =>
      _snapshot(await api.get(ApiConstants.subscriptionCurrent));
  @override
  Future<SubscriptionSnapshot> sync() async =>
      _snapshot(await api.post('/subscriptions/sync'));
  @override
  Future<SubscriptionInvoice> checkout(
    String plan,
    String cycle,
    String key,
  ) async => _invoice(
    await api.post(
      '/subscriptions/checkout',
      data: {'plan': plan, 'cycle': cycle},
      idempotencyKey: key,
    ),
  );
}
