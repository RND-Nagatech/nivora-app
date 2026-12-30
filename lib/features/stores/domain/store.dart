import 'dart:typed_data';

class Store {
  final String id;
  final String name;
  final String? picName, phone, addressText, mapsUrl, notes;
  final String status;
  final String? photoVersion;
  bool get hasPhoto => photoVersion?.isNotEmpty == true;
  const Store({
    required this.id,
    required this.name,
    required this.status,
    this.picName,
    this.phone,
    this.addressText,
    this.mapsUrl,
    this.notes,
    this.photoVersion,
  });
}

abstract interface class StoresRepository {
  Future<List<Store>> list(String search);
  Future<Store> create(Map<String, String> input);
  Future<Store> update(String id, Map<String, String> input);
  Future<void> archive(String id);
  Future<Store> uploadPhoto(String id, Uint8List bytes, String filename);
  Future<Store> removePhoto(String id);
  Future<Uint8List> photo(String id);
}
