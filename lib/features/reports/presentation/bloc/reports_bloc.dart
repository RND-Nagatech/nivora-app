import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../shared/errors/app_failure.dart';
import '../../domain/repositories/report_files.dart';
import '../../domain/repositories/reports_repository.dart';
import '../../domain/usecases/load_report.dart';
import 'reports_event.dart';
import 'reports_state.dart';

class ReportsBloc extends Bloc<ReportsEvent, ReportsState> {
  final LoadReport load;
  final ReportsRepository repository;
  final ReportFiles files;
  int _request = 0;
  ReportsBloc(this.load, this.repository, this.files)
    : super(const ReportsState()) {
    on<ReportOpened>((e, emit) async {
      ++_request;
      emit(ReportsState(kind: e.kind, month: e.month));
      if (e.kind != null) await _load(emit);
    });
    on<ReportMonthChanged>((e, emit) async {
      emit(state.copy(month: e.month, clearReport: true, clearError: true));
      if (state.kind != null) await _load(emit);
    });
    on<ReportFiltersChanged>((e, emit) async {
      emit(
        state.copy(
          storeId: e.storeId,
          productId: e.productId,
          clearFilters: true,
          clearReport: true,
          clearError: true,
        ),
      );
      await _load(emit);
    });
    on<ReportRetried>((e, emit) => _load(emit));
    on<ReportOptionsRequested>((e, emit) async {
      if (state.optionsStatus == ReportStatus.loading ||
          state.options != null) {
        return;
      }
      emit(state.copy(optionsStatus: ReportStatus.loading, clearError: true));
      try {
        final options = await repository.options();
        if (!emit.isDone) {
          emit(state.copy(optionsStatus: ReportStatus.ready, options: options));
        }
      } catch (e) {
        if (!emit.isDone) {
          emit(
            state.copy(
              optionsStatus: ReportStatus.failure,
              error: e is AppFailure ? e.message : 'Filter belum dapat dimuat.',
            ),
          );
        }
      }
    });
    on<ReportExportRequested>((e, emit) async {
      final report = state.report;
      if (report == null || state.exporting) return;
      emit(state.copy(exporting: true));
      try {
        final saved = await files.save(report, e.format);
        if (!emit.isDone) {
          emit(
            state.copy(
              exporting: false,
              notice: saved
                  ? 'Laporan berhasil disimpan.'
                  : 'Penyimpanan dibatalkan.',
              noticeId: state.noticeId + 1,
            ),
          );
        }
      } catch (error) {
        if (!emit.isDone) {
          emit(
            state.copy(
              exporting: false,
              notice: error is AppFailure
                  ? error.message
                  : 'Laporan belum dapat diekspor.',
              noticeId: state.noticeId + 1,
            ),
          );
        }
      }
    });
  }

  Future<void> _load(Emitter<ReportsState> emit) async {
    final kind = state.kind;
    if (kind == null) return;
    final request = ++_request;
    final month = state.month, store = state.storeId, product = state.productId;
    emit(state.copy(status: ReportStatus.loading, clearError: true));
    try {
      final report = await load(
        kind,
        month,
        storeId: store,
        productId: product,
      );
      if (!emit.isDone && request == _request) {
        emit(state.copy(status: ReportStatus.ready, report: report));
      }
    } catch (e) {
      if (!emit.isDone && request == _request) {
        emit(
          state.copy(
            status: ReportStatus.failure,
            clearReport: true,
            error: e is AppFailure ? e.message : 'Laporan belum dapat dimuat.',
          ),
        );
      }
    }
  }
}
