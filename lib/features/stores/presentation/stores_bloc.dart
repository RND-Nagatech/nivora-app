import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/store.dart';
import 'stores_event.dart';
import 'stores_state.dart';
export 'stores_event.dart';
export 'stores_state.dart';

class StoresBloc extends Bloc<StoresEvent, StoresState> {
  final StoresRepository repository;
  int _listRevision = 0;
  StoresBloc(this.repository) : super(const StoresState()) {
    on<StoresRequested>((event, emit) async {
      final revision = ++_listRevision;
      emit(state.copyWith(status: StoresStatus.loading, search: event.search));
      try {
        final items = await repository.list(event.search);
        if (revision != _listRevision) return;
        emit(state.copyWith(status: StoresStatus.ready, items: items));
      } catch (error) {
        if (revision != _listRevision) return;
        emit(
          state.copyWith(status: StoresStatus.failure, error: error.toString()),
        );
      }
    });
    on<StoreSaved>((event, emit) async {
      if (state.status == StoresStatus.saving) return;
      _listRevision++;
      emit(state.copyWith(status: StoresStatus.saving, photoFailed: false));
      try {
        var savedStore = event.old == null
            ? await repository.create(event.input)
            : await repository.update(event.old!.id, event.input);
        var photoFailed = false;
        try {
          if (event.photo != null && event.photoName != null) {
            savedStore = await repository.uploadPhoto(
              savedStore.id,
              event.photo!,
              event.photoName!,
            );
          } else if (event.removePhoto) {
            savedStore = await repository.removePhoto(savedStore.id);
          }
        } catch (_) {
          photoFailed = true;
        }
        emit(
          state.copyWith(
            status: StoresStatus.ready,
            items: [
              ...state.items.where((item) => item.id != savedStore.id),
              if (state.search.isEmpty ||
                  savedStore.name.toLowerCase().contains(
                    state.search.toLowerCase(),
                  ))
                savedStore,
            ],
            savedStore: savedStore,
            photoFailed: photoFailed,
            saved: state.saved + 1,
          ),
        );
      } catch (error) {
        emit(
          state.copyWith(status: StoresStatus.failure, error: error.toString()),
        );
      }
    });
    on<StoreArchived>((event, emit) async {
      if (state.status == StoresStatus.saving) return;
      _listRevision++;
      emit(state.copyWith(status: StoresStatus.saving));
      try {
        await repository.archive(event.id);
        emit(
          state.copyWith(
            status: StoresStatus.ready,
            items: await repository.list(state.search),
            saved: state.saved + 1,
          ),
        );
      } catch (error) {
        emit(
          state.copyWith(status: StoresStatus.failure, error: error.toString()),
        );
      }
    });
  }
}
