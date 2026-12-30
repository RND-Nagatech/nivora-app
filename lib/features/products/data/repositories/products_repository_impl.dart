import 'dart:typed_data';
import '../../../../shared/errors/app_failure.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/products_repository.dart';
import '../datasources/products_remote_source.dart';
import '../models/product_model.dart';

class ProductsRepositoryImpl implements ProductsRepository {
  final ProductsRemoteSource remote;
  const ProductsRepositoryImpl(this.remote);
  Map<String, dynamic> _map(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const AppFailure(
        'Format data produk tidak sesuai.',
        code: 'INVALID_RESPONSE',
      );
    }
    return value;
  }

  Product _product(Object? value) {
    try {
      return ProductModel.parse(value);
    } on FormatException {
      throw const AppFailure(
        'Format data produk tidak sesuai.',
        code: 'INVALID_RESPONSE',
      );
    }
  }

  @override
  Future<ProductPageData> list({String search = '', int page = 1}) async {
    final json = _map(await remote.list(search, page));
    return ProductPageData(
      workspaceReady: json['workspaceReady'] == true,
      items: (json['items'] as List).map(_product).toList(),
      total: json['total'] as int,
      page: json['page'] as int,
    );
  }

  @override
  Future<void> createWorkspace(String businessName) async {
    await remote.createWorkspace(businessName);
  }

  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  @override
  Future<ProductSaveResult> save(
    ProductInput input, {
    String? id,
    Uint8List? photo,
    String? photoName,
  }) async {
    final body = <String, Object?>{
      'name': input.name,
      'sku': input.sku ?? '',
      'unit': input.unit,
      if (id == null || input.datesChanged) ...{
        'productionDate': _date(input.productionDate),
        'expiryDate': _date(input.expiryDate),
      },
      if (id == null) 'initialStock': input.initialStock,
      if (input.referencePrice != null)
        'baseReferencePrice': input.referencePrice,
      if (id != null && input.referencePrice == null)
        'baseReferencePrice': null,
    };
    var product = _product(
      id == null ? await remote.create(body) : await remote.update(id, body),
    );
    if (photo != null && photoName != null) {
      try {
        product = _product(await remote.upload(product.id, photo, photoName));
      } catch (_) {
        return ProductSaveResult(product, photoFailed: true);
      }
    }
    return ProductSaveResult(product);
  }

  @override
  Future<Product> archive(String id) async =>
      _product(await remote.archive(id));
  @override
  Future<Uint8List> photo(String id) async =>
      Uint8List.fromList(await remote.photo(id));
}
