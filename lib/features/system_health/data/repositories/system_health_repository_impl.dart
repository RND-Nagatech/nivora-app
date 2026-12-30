import '../../domain/entities/service_health.dart';
import '../../domain/repositories/system_health_repository.dart';
import '../datasources/system_health_remote_source.dart';
import '../models/service_health_model.dart';

class SystemHealthRepositoryImpl implements SystemHealthRepository {
  final SystemHealthRemoteSource _remote;
  const SystemHealthRepositoryImpl(this._remote);
  @override
  Future<ServiceHealth> checkReadiness() async =>
      ServiceHealthModel.fromResponse(await _remote.checkReadiness());
}
