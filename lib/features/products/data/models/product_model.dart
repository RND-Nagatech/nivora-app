import '../../domain/entities/product.dart';

abstract final class ProductModel {
  static DateTime? _date(Object? value) {
    if (value is! String) return null;
    final parsed = DateTime.tryParse(value);
    return parsed == null
        ? null
        : DateTime(parsed.year, parsed.month, parsed.day);
  }

  static Product parse(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Format produk tidak sesuai.');
    }
    final id = value['_id'];
    final name = value['name'];
    final unit = value['unit'];
    final shelfLife = value['defaultShelfLifeDays'];
    final stock = value['ownerAvailableQty'];
    final status = value['status'];
    final sku = value['sku'];
    final imageUrl = value['imageUrl'];
    final price = value['baseReferencePrice'];
    if (id is! String ||
        id.isEmpty ||
        name is! String ||
        name.isEmpty ||
        unit is! String ||
        shelfLife is! int ||
        stock is! int ||
        status is! String ||
        (sku != null && sku is! String) ||
        (imageUrl != null && imageUrl is! String) ||
        (price != null && price is! int)) {
      throw const FormatException('Isi produk tidak sesuai.');
    }
    return Product(
      id: id,
      name: name,
      sku: sku as String?,
      hasPhoto: imageUrl is String && imageUrl.isNotEmpty,
      unit: unit,
      defaultShelfLifeDays: shelfLife,
      productionDate: _date(value['productionDate']),
      expiryDate: _date(value['expiryDate']),
      stock: stock,
      referencePrice: price as int?,
      status: status,
    );
  }
}
