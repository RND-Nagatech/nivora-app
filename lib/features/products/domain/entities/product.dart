class Product {
  final String id;
  final String name;
  final String? sku;
  final bool hasPhoto;
  final String unit;
  final int defaultShelfLifeDays;
  final DateTime? productionDate;
  final DateTime? expiryDate;
  final int stock;
  final int? referencePrice;
  final String status;
  const Product({
    required this.id,
    required this.name,
    this.sku,
    required this.hasPhoto,
    required this.unit,
    required this.defaultShelfLifeDays,
    this.productionDate,
    this.expiryDate,
    required this.stock,
    this.referencePrice,
    required this.status,
  });
}

class ProductPageData {
  final bool workspaceReady;
  final List<Product> items;
  final int total;
  final int page;
  const ProductPageData({
    required this.workspaceReady,
    required this.items,
    required this.total,
    required this.page,
  });
}

abstract final class ProductShelfLife {
  static const minDays = 3;

  static int daysBetween(DateTime production, DateTime expiry) =>
      DateTime.utc(expiry.year, expiry.month, expiry.day)
          .difference(
            DateTime.utc(production.year, production.month, production.day),
          )
          .inDays;
}

class ProductInput {
  final String name;
  final String? sku;
  final String unit;
  final DateTime productionDate;
  final DateTime expiryDate;
  final int initialStock;
  final int? referencePrice;
  final bool datesChanged;
  const ProductInput({
    required this.name,
    this.sku,
    required this.unit,
    required this.productionDate,
    required this.expiryDate,
    required this.initialStock,
    this.referencePrice,
    this.datesChanged = true,
  });
}

class ProductSaveResult {
  final Product product;
  final bool photoFailed;
  const ProductSaveResult(this.product, {this.photoFailed = false});
}
