import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../../shared/network/api_client.dart';
import '../../../../utils/constants.dart';

class ProductsRemoteSource {
  final ApiClient api;
  const ProductsRemoteSource(this.api);
  Future<Object?> list(String search, int page) => api.get(
    ApiConstants.products,
    query: {'search': search, 'page': page, 'limit': 20},
  );
  Future<Object?> createWorkspace(String businessName) =>
      api.post(ApiConstants.workspaces, data: {'businessName': businessName});
  Future<Object?> create(Map<String, Object?> input) =>
      api.post(ApiConstants.products, data: input);
  Future<Object?> update(String id, Map<String, Object?> input) =>
      api.patch('${ApiConstants.products}/$id', data: input);
  Future<Object?> archive(String id) =>
      api.post('${ApiConstants.products}/$id/archive');
  Future<Object?> upload(String id, Uint8List bytes, String filename) async {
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
    return api.post('${ApiConstants.products}/$id/photo', data: form);
  }

  Future<List<int>> photo(String id) =>
      api.getBytes('${ApiConstants.products}/$id/photo');
}
