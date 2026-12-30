import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/consignments_repository.dart';
import 'consignments_event.dart';
import 'consignments_state.dart';

class ConsignmentsBloc extends Bloc<ConsignmentsEvent, ConsignmentsState> {
  final ConsignmentsRepository repository;
  int _loadGeneration = 0;
  int _optionsGeneration = 0;

  ConsignmentsBloc(this.repository) : super(const ConsignmentsState()) {
    on<ConsignmentsRequested>(_load);
    on<ConsignmentOptionsRequested>(_loadOptions);
    on<ConsignmentSubmitted>(_submit);
    on<ConsignmentsNextPageRequested>((event, emit) async {
      final current = state;
      if (current.status != ConsignmentsStatus.ready ||
          current.loadingMore ||
          current.items.length >= current.total) {
        return;
      }
      final generation = _loadGeneration;
      emit(current.copyWith(loadingMore: true));
      try {
        final result = await repository.list(
          status: current.selectedStatus,
          storeIds: current.selectedStoreIds,
          productIds: current.selectedProductIds,
          fromDate: current.fromDate,
          toDate: current.toDate,
          search: current.search,
          page: current.page + 1,
        );
        if (generation != _loadGeneration || emit.isDone) return;
        emit(
          state.copyWith(
            items: [...current.items, ...result.items],
            total: result.total,
            page: result.page,
            loadingMore: false,
          ),
        );
      } catch (error) {
        if (generation != _loadGeneration || emit.isDone) return;
        emit(
          state.copyWith(
            loadingMore: false,
            error: error.toString().replaceFirst('Exception: ', ''),
          ),
        );
      }
    });
    on<ConsignmentStoreCreated>((event, emit) async {
      if (state.submitting) return;
      emit(state.copyWith(submitting: true));
      try {
        final store = await repository.createStore(event.name);
        if (!emit.isDone) {
          emit(state.copyWith(submitting: false, createdStoreId: store.id));
        }
      } catch (error) {
        if (!emit.isDone) {
          emit(
            state.copyWith(
              submitting: false,
              error: error.toString().replaceFirst('Exception: ', ''),
            ),
          );
        }
      }
    });
  }

  Future<void> _load(
    ConsignmentsRequested event,
    Emitter<ConsignmentsState> emit,
  ) async {
    final generation = ++_loadGeneration;
    emit(
      state.copyWith(
        status: ConsignmentsStatus.loading,
        page: 1,
        loadingMore: false,
        selectedStatus: event.status,
        selectedStoreIds: event.storeIds,
        selectedProductIds: event.productIds,
        fromDate: event.fromDate,
        clearFromDate: event.clearPeriod,
        toDate: event.toDate,
        clearToDate: event.clearPeriod,
        search: event.search,
        error: null,
      ),
    );
    try {
      final result = await repository.list(
        status: event.status,
        storeIds: event.storeIds,
        productIds: event.productIds,
        fromDate: event.fromDate,
        toDate: event.toDate,
        search: event.search,
      );
      if (generation != _loadGeneration || emit.isDone) return;
      emit(
        state.copyWith(
          status: ConsignmentsStatus.ready,
          workspaceReady: result.workspaceReady,
          items: result.items,
          total: result.total,
          summary: result.summary,
          selectedStatus: event.status,
          error: null,
        ),
      );
    } catch (error) {
      if (generation != _loadGeneration || emit.isDone) return;
      emit(
        state.copyWith(
          status: ConsignmentsStatus.failure,
          error: error.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _loadOptions(
    ConsignmentOptionsRequested event,
    Emitter<ConsignmentsState> emit,
  ) async {
    final generation = ++_optionsGeneration;
    emit(
      state.copyWith(
        optionsLoading: true,
        error: null,
        clearCreatedStore: true,
      ),
    );
    try {
      final options = await repository.options(
        storeId: event.storeId,
        asOf: event.asOf,
      );
      if (generation != _optionsGeneration || emit.isDone) return;
      emit(
        state.copyWith(options: options, optionsLoading: false, error: null),
      );
    } catch (error) {
      if (generation != _optionsGeneration || emit.isDone) return;
      emit(
        state.copyWith(
          optionsLoading: false,
          error: error.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> _submit(
    ConsignmentSubmitted event,
    Emitter<ConsignmentsState> emit,
  ) async {
    if (state.submitting) return;
    emit(
      state.copyWith(
        submitting: true,
        error: null,
        clearSubmitted: true,
        clearSubmittedConfirmed: true,
      ),
    );
    try {
      String id;
      if (event.draftId != null) {
        id = event.draftId!;
        await repository.updateDraft(event.draftId!, event.input);
        if (event.confirm) {
          await repository.confirm(
            event.draftId!,
            operationKey: event.operationKey,
          );
        }
      } else {
        id = await repository.create(
          event.input,
          confirm: event.confirm,
          operationKey: event.operationKey,
        );
      }
      if (emit.isDone) return;
      emit(
        state.copyWith(
          submitting: false,
          submitted: true,
          submittedConfirmed: event.confirm,
          submittedId: id,
        ),
      );
    } catch (error) {
      if (emit.isDone) return;
      emit(
        state.copyWith(
          submitting: false,
          error: error.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }
}
