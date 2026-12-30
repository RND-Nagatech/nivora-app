import 'dart:typed_data';
import '../entities/product.dart';

abstract class ProductsRepository {
  Future<ProductPageData> list({String search = '', int page = 1});
  Future<void> createWorkspace(String businessName);
  Future<ProductSaveResult> save(
    ProductInput input, {
    String? id,
    Uint8List? photo,
    String? photoName,
  });
  Future<Product> archive(String id);
  Future<Uint8List> photo(String id);
}
