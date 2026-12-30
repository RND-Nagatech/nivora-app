import 'dart:typed_data';
import '../domain/store.dart';

sealed class StoresEvent {
  const StoresEvent();
}

final class StoresRequested extends StoresEvent {
  final String search;
  const StoresRequested([this.search = '']);
}

final class StoreSaved extends StoresEvent {
  final Store? old;
  final Map<String, String> input;
  final Uint8List? photo;
  final String? photoName;
  final bool removePhoto;
  const StoreSaved(
    this.old,
    this.input, {
    this.photo,
    this.photoName,
    this.removePhoto = false,
  });
}

final class StoreArchived extends StoresEvent {
  final String id;
  const StoreArchived(this.id);
}
