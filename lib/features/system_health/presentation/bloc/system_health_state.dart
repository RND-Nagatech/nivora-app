import '../../domain/entities/service_health.dart';

enum SystemHealthStatus { initial, loading, ready, failure }

class SystemHealthState {
  final SystemHealthStatus status;
  final ServiceHealth? health;
  final String? message;
  final String? failureCode;
  const SystemHealthState({
    this.status = SystemHealthStatus.initial,
    this.health,
    this.message,
    this.failureCode,
  });
}
