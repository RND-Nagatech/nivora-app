import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../shared/errors/app_failure.dart';
import '../../domain/usecases/load_dashboard.dart';
import 'home_event.dart';
import 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final LoadDashboard loadDashboard;
  int _latestRequest = 0;
  HomeBloc(this.loadDashboard)
    : super(
        HomeState(month: DateTime.now().toIso8601String().substring(0, 7)),
      ) {
    on<HomeRequested>(_load);
    on<SalesAmountVisibilityToggled>((event, emit) {
      emit(
        HomeState(
          status: state.status,
          month: state.month,
          dashboard: state.dashboard,
          error: state.error,
          salesAmountVisible: !state.salesAmountVisible,
        ),
      );
    });
  }

  Future<void> _load(HomeRequested event, Emitter<HomeState> emit) async {
    final request = ++_latestRequest;
    emit(
      HomeState(
        status: HomeStatus.loading,
        month: event.month,
        dashboard: state.month == event.month ? state.dashboard : null,
        salesAmountVisible: state.salesAmountVisible,
      ),
    );
    try {
      final dashboard = await loadDashboard(event.month);
      if (!emit.isDone && request == _latestRequest) {
        emit(
          HomeState(
            status: HomeStatus.ready,
            month: event.month,
            dashboard: dashboard,
            salesAmountVisible: state.salesAmountVisible,
          ),
        );
      }
    } on AppFailure catch (failure) {
      if (!emit.isDone && request == _latestRequest) {
        emit(
          HomeState(
            status: HomeStatus.failure,
            month: event.month,
            error: failure.message,
            errorCode: failure.code,
            dashboard: failure.code == 'SUBSCRIPTION_REQUIRED'
                ? null
                : state.dashboard,
            salesAmountVisible: state.salesAmountVisible,
          ),
        );
      }
    } catch (_) {
      if (!emit.isDone && request == _latestRequest) {
        emit(
          HomeState(
            status: HomeStatus.failure,
            month: event.month,
            error: 'Ringkasan belum dapat dimuat.',
            dashboard: state.dashboard,
            salesAmountVisible: state.salesAmountVisible,
          ),
        );
      }
    }
  }
}
