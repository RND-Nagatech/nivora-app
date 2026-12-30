import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../shared/errors/app_failure.dart';
import '../../domain/usecases/check_system_health.dart';
import 'system_health_event.dart';
import 'system_health_state.dart';

class SystemHealthBloc extends Bloc<SystemHealthEvent, SystemHealthState> {
  final CheckSystemHealth _check;
  bool _checking = false;
  SystemHealthBloc(this._check) : super(const SystemHealthState()) {
    on<SystemHealthCheckRequested>(_onCheckRequested);
  }
  Future<void> _onCheckRequested(
    SystemHealthCheckRequested event,
    Emitter<SystemHealthState> emit,
  ) async {
    if (_checking) return;
    _checking = true;
    emit(const SystemHealthState(status: SystemHealthStatus.loading));
    try {
      final health = await _check();
      if (!emit.isDone) {
        emit(
          SystemHealthState(status: SystemHealthStatus.ready, health: health),
        );
      }
    } on AppFailure catch (failure) {
      if (!emit.isDone) {
        emit(
          SystemHealthState(
            status: SystemHealthStatus.failure,
            message: failure.message,
            failureCode: failure.code,
          ),
        );
      }
    } catch (_) {
      if (!emit.isDone) {
        emit(
          const SystemHealthState(
            status: SystemHealthStatus.failure,
            message: 'Kesiapan layanan belum dapat diperiksa.',
            failureCode: 'UNKNOWN',
          ),
        );
      }
    } finally {
      _checking = false;
    }
  }
}
