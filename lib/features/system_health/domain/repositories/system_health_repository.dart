import '../entities/service_health.dart';

abstract interface class SystemHealthRepository {
  Future<ServiceHealth> checkReadiness();
}
