import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../shared/network/api_client.dart';
import '../../../shared/errors/app_failure.dart';
import '../../../utils/constants.dart';
import '../domain/store.dart';

class StoresRepositoryImpl implements StoresRepository {
  final ApiClient api;
  const StoresRepositoryImpl(this.api);
  Store _parse(Object? value) {
    if (value is! Map) {
      throw const AppFailure(
        'Format data mitra toko tidak sesuai.',
        code: 'INVALID_RESPONSE',
      );
    }
    final row = Map<String, dynamic>.from(value);
    if (row['_id'] is! String ||
        row['name'] is! String ||
        row['status'] is! String) {
      throw const AppFailure(
        'Format data mitra toko tidak sesuai.',
        code: 'INVALID_RESPONSE',
      );
    }
    String? optional(String key) =>
        row[key] is String && (row[key] as String).isNotEmpty
        ? row[key] as String
        : null;
    return Store(
      id: row['_id'] as String,
      name: row['name'] as String,
      status: row['status'] as String,
      picName: optional('picName'),
      phone: optional('phone'),
      addressText: optional('addressText'),
      mapsUrl: optional('mapsUrl'),
      notes: optional('notes'),
      photoVersion: optional('imageUrl'),
    );
  }

  @override
  Future<List<Store>> list(String search) async {
    final response = await api.get(
      ApiConstants.stores,
      query: {'search': search},
    );
    if (response is! Map) {
      throw const AppFailure(
        'Format daftar mitra toko tidak sesuai.',
        code: 'INVALID_RESPONSE',
      );
    }
    final envelope = Map<String, dynamic>.from(response);
    // ApiClient removes the API envelope. Support one extra envelope from
    // older deployments while keeping malformed responses visible as errors.
    final nested = envelope['data'];
    final data = !envelope.containsKey('items') && nested is Map
        ? Map<String, dynamic>.from(nested)
        : envelope;
    final rawItems = data['items'];
    if (rawItems is! List) {
      if (kDebugMode) {
        debugPrint(
          'Mitra Toko: respons tidak memiliki daftar items; '
          'keys=${envelope.keys.toList()}, payloadKeys=${data.keys.toList()}',
        );
      }
      throw const AppFailure(
        'Format daftar mitra toko tidak sesuai.',
        code: 'INVALID_RESPONSE',
      );
    }
    return rawItems.map(_parse).toList();
  }

  @override
  Future<Store> create(Map<String, String> input) async =>
      _parse(await api.post(ApiConstants.stores, data: input));
  @override
  Future<Store> update(String id, Map<String, String> input) async =>
      _parse(await api.patch('${ApiConstants.stores}/$id', data: input));
  @override
  Future<Store> uploadPhoto(String id, Uint8List bytes, String filename) async {
    final type = filename.toLowerCase().endsWith('.png')
        ? DioMediaType('image', 'png')
        : DioMediaType('image', 'jpeg');
    final form = FormData.fromMap({
      'photo': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: type,
      ),
    });
    return _parse(
      await api.post('${ApiConstants.stores}/$id/photo', data: form),
    );
  }

  @override
  Future<Store> removePhoto(String id) async =>
      _parse(await api.delete('${ApiConstants.stores}/$id/photo'));

  @override
  Future<Uint8List> photo(String id) async => Uint8List.fromList(
    await api.getBytes('${ApiConstants.stores}/$id/photo'),
  );

  @override
  Future<void> archive(String id) async {
    await api.post('${ApiConstants.stores}/$id/archive');
  }
}
