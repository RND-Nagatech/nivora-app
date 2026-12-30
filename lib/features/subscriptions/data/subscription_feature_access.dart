import '../../../shared/errors/app_failure.dart';
import '../../../shared/network/api_client.dart';

class SubscriptionFeatureAccess {
  final ApiClient api;
  const SubscriptionFeatureAccess(this.api);
  Future<void> require(String feature) async {
    await api.post('/subscriptions/authorize', data: {'feature': feature});
  }

  Future<bool> can(String feature) async {
    try {
      await require(feature);
      return true;
    } on AppFailure {
      return false;
    }
  }
}
