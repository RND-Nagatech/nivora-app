import '../entities/service_health.dart';
import '../repositories/system_health_repository.dart';

class CheckSystemHealth {
  final SystemHealthRepository _repository;
  const CheckSystemHealth(this._repository);
  Future<ServiceHealth> call() => _repository.checkReadiness();
}
