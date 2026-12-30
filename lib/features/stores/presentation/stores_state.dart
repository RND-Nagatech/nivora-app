import '../domain/store.dart';

enum StoresStatus { initial, loading, ready, saving, failure }

class StoresState {
  final StoresStatus status;
  final List<Store> items;
  final String search;
  final String? error;
  final int saved;
  final Store? savedStore;
  final bool photoFailed;
  const StoresState({
    this.status = StoresStatus.initial,
    this.items = const [],
    this.search = '',
    this.error,
    this.saved = 0,
    this.savedStore,
    this.photoFailed = false,
  });
  StoresState copyWith({
    StoresStatus? status,
    List<Store>? items,
    String? search,
    String? error,
    int? saved,
    Store? savedStore,
    bool? photoFailed,
  }) => StoresState(
    status: status ?? this.status,
    items: items ?? this.items,
    search: search ?? this.search,
    error: error,
    saved: saved ?? this.saved,
    savedStore: savedStore ?? this.savedStore,
    photoFailed: photoFailed ?? this.photoFailed,
  );
}
