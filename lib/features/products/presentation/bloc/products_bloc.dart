import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../shared/errors/app_failure.dart';
import '../../domain/repositories/products_repository.dart';
import 'products_event.dart';
import 'products_state.dart';

class ProductsBloc extends Bloc<ProductsEvent, ProductsState> {
  final ProductsRepository repository;
  int _latest = 0;
  bool _mutating = false;
  ProductsBloc(this.repository) : super(const ProductsState()) {
    on<ProductsRequested>(_load);
    on<WorkspaceSubmitted>(_workspace);
    on<ProductSubmitted>(_save);
    on<ProductArchived>(_archive);
  }
  Future<void> _load(
    ProductsRequested event,
    Emitter<ProductsState> emit,
  ) async {
    final request = ++_latest;
    emit(
      ProductsState(
        status: ProductsStatus.loading,
        items: state.items,
        workspaceReady: state.workspaceReady,
        workspaceKnown: state.workspaceKnown,
        search: event.search,
        page: state.page,
        total: state.total,
      ),
    );
    try {
      final data = await repository.list(
        search: event.search,
        page: event.page,
      );
      if (emit.isDone || request != _latest) return;
      emit(
        ProductsState(
          status: ProductsStatus.ready,
          items: event.page > 1 ? [...state.items, ...data.items] : data.items,
          workspaceReady: data.workspaceReady,
          workspaceKnown: true,
          search: event.search,
          page: data.page,
          total: data.total,
        ),
      );
    } catch (error) {
      if (emit.isDone || request != _latest) return;
      emit(
        ProductsState(
          status: ProductsStatus.failure,
          error: _message(error),
          items: state.items,
          workspaceReady: state.workspaceReady,
          workspaceKnown: state.workspaceKnown,
          search: event.search,
          page: state.page,
          total: state.total,
        ),
      );
    }
  }

  Future<void> _workspace(
    WorkspaceSubmitted event,
    Emitter<ProductsState> emit,
  ) async {
    if (_mutating) return;
    _mutating = true;
    emit(
      ProductsState(
        status: ProductsStatus.submitting,
        items: state.items,
        workspaceKnown: true,
      ),
    );
    try {
      await repository.createWorkspace(event.businessName);
      if (!isClosed) add(const ProductsRequested());
    } catch (error) {
      if (!emit.isDone) {
        emit(
          ProductsState(
            status: ProductsStatus.failure,
            error: _message(error),
            workspaceKnown: true,
          ),
        );
      }
    } finally {
      _mutating = false;
    }
  }

  Future<void> _save(
    ProductSubmitted event,
    Emitter<ProductsState> emit,
  ) async {
    if (_mutating) return;
    _mutating = true;
    emit(const ProductsState(status: ProductsStatus.submitting));
    try {
      final result = await repository.save(
        event.input,
        id: event.id,
        photo: event.photo,
        photoName: event.photoName,
      );
      if (!emit.isDone) {
        emit(
          ProductsState(
            status: ProductsStatus.saved,
            photoFailed: result.photoFailed,
          ),
        );
      }
    } catch (error) {
      if (!emit.isDone) {
        emit(
          ProductsState(status: ProductsStatus.failure, error: _message(error)),
        );
      }
    } finally {
      _mutating = false;
    }
  }

  Future<void> _archive(
    ProductArchived event,
    Emitter<ProductsState> emit,
  ) async {
    if (_mutating) return;
    _mutating = true;
    emit(const ProductsState(status: ProductsStatus.submitting));
    try {
      await repository.archive(event.id);
      if (!emit.isDone) emit(const ProductsState(status: ProductsStatus.saved));
    } catch (error) {
      if (!emit.isDone) {
        emit(
          ProductsState(status: ProductsStatus.failure, error: _message(error)),
        );
      }
    } finally {
      _mutating = false;
    }
  }

  String _message(Object error) => error is AppFailure
      ? error.message
      : 'Permintaan produk belum berhasil. Coba lagi.';
}
