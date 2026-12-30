import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/features/system_health/domain/entities/service_health.dart';
import 'package:nivora/features/system_health/domain/repositories/system_health_repository.dart';
import 'package:nivora/features/system_health/domain/usecases/check_system_health.dart';
import 'package:nivora/features/system_health/presentation/bloc/system_health_bloc.dart';
import 'package:nivora/features/system_health/presentation/bloc/system_health_event.dart';
import 'package:nivora/features/system_health/presentation/bloc/system_health_state.dart';
import 'package:nivora/shared/errors/app_failure.dart';

class FakeHealth implements SystemHealthRepository {
  final Future<ServiceHealth> Function() load;
  FakeHealth(this.load);
  @override
  Future<ServiceHealth> checkReadiness() => load();
}

void main() {
  test('duplicate check events do not overlap requests', () async {
    var calls = 0;
    final pending = Completer<ServiceHealth>();
    final bloc = SystemHealthBloc(
      CheckSystemHealth(
        FakeHealth(() {
          calls++;
          return pending.future;
        }),
      ),
    );
    final loading = bloc.stream.firstWhere(
      (state) => state.status == SystemHealthStatus.loading,
    );
    bloc.add(const SystemHealthCheckRequested());
    await loading;
    bloc.add(const SystemHealthCheckRequested());
    await Future<void>.delayed(Duration.zero);
    expect(calls, 1);
    final ready = bloc.stream.firstWhere(
      (state) => state.status == SystemHealthStatus.ready,
    );
    pending.complete(
      ServiceHealth(service: 'nivora-api', checkedAt: DateTime.utc(2026)),
    );
    await ready;
    await bloc.close();
  });
  test(
    'safe backend failure is a retryable failure state, never empty success',
    () async {
      final bloc = SystemHealthBloc(
        CheckSystemHealth(
          FakeHealth(() async {
            throw const AppFailure(
              'Layanan belum siap.',
              code: 'DATABASE_UNAVAILABLE',
            );
          }),
        ),
      );
      final failed = bloc.stream.firstWhere(
        (state) => state.status == SystemHealthStatus.failure,
      );
      bloc.add(const SystemHealthCheckRequested());
      final state = await failed;
      expect(state.health, isNull);
      expect(state.message, 'Layanan belum siap.');
      expect(state.failureCode, 'DATABASE_UNAVAILABLE');
      await bloc.close();
    },
  );
}
