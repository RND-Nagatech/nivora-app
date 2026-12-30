import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../shared/errors/app_failure.dart';
import '../domain/inspection.dart';
import 'inspections_event.dart';
import 'inspections_state.dart';

class InspectionsBloc extends Bloc<InspectionsEvent, InspectionsState> {
  final InspectionsRepository repository;
  int _revision = 0;
  String _message(Object error) => error is AppFailure
      ? error.message
      : 'Data belum dapat dimuat. Silakan coba lagi.';
  InspectionsBloc(this.repository) : super(const InspectionsState()) {
    on<InspectionsRequested>((event, emit) async {
      final revision = ++_revision;
      emit(
        InspectionsState(status: InspectionsStatus.loading, query: event.query),
      );
      try {
        final data = await repository.list(event.query, 1);
        if (revision == _revision) {
          emit(
            InspectionsState(
              status: InspectionsStatus.ready,
              query: event.query,
              data: data,
            ),
          );
        }
      } catch (error) {
        if (revision == _revision) {
          emit(
            InspectionsState(
              status: InspectionsStatus.failure,
              query: event.query,
              error: _message(error),
            ),
          );
        }
      }
    });
    on<InspectionsMoreRequested>((event, emit) async {
      if (state.loadingMore ||
          state.status != InspectionsStatus.ready ||
          state.data.length >= state.data.total) {
        return;
      }
      final revision = _revision;
      final before = state;
      emit(state.copyWith(loadingMore: true));
      try {
        final next = await repository.list(before.query, before.data.page + 1);
        if (revision != _revision) return;
        emit(
          state.copyWith(
            loadingMore: false,
            data: InspectionPageData(
              stores: [...before.data.stores, ...next.stores],
              batches: [...before.data.batches, ...next.batches],
              returns: [...before.data.returns, ...next.returns],
              history: [...before.data.history, ...next.history],
              page: next.page,
              total: next.total,
              workspaceReady: next.workspaceReady,
            ),
          ),
        );
      } catch (error) {
        if (revision == _revision) {
          emit(state.copyWith(loadingMore: false, error: _message(error)));
        }
      }
    });
    on<InspectionReturnReceived>((event, emit) async {
      if (state.receivingId != null) return;
      emit(state.copyWith(receivingId: event.id));
      try {
        await repository.receive(
          event.id,
          discard: event.discard,
          reason: event.reason,
        );
        emit(state.copyWith(notice: 'Penerimaan barang berhasil dicatat.'));
        add(InspectionsRequested(state.query));
      } catch (error) {
        emit(state.copyWith(error: _message(error)));
      }
    });
  }
}
