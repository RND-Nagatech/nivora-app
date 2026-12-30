import 'dart:typed_data';

class Consignment {
  final String id;
  final String documentNo;
  final String storeId;
  final String storeNameSnapshot;
  final String consignmentDate;
  final String status;
  final int itemCount;
  final int totalQty;
  final int totalValue;
  final String? nearestExpiry;
  final ConsignmentItemPreview? firstItem;

  const Consignment({
    required this.id,
    required this.documentNo,
    required this.storeId,
    required this.storeNameSnapshot,
    required this.consignmentDate,
    required this.status,
    required this.itemCount,
    required this.totalQty,
    required this.totalValue,
    this.nearestExpiry,
    this.firstItem,
  });
}

class ConsignmentDetail {
  final String id;
  final String documentNo;
  final String storeId;
  final String storeName;
  final String status;
  final DateTime consignmentDate;
  final String? notes;
  final String? voidReason;
  final String? storeMapsUrl;
  final bool voidable;
  final bool storeHasPhoto;
  final List<ConsignmentDetailItem> items;

  const ConsignmentDetail({
    required this.id,
    required this.documentNo,
    required this.storeId,
    required this.storeName,
    required this.status,
    required this.consignmentDate,
    required this.items,
    this.notes,
    this.voidReason,
    this.storeMapsUrl,
    this.voidable = true,
    this.storeHasPhoto = false,
  });

  int get totalQty => items.fold(0, (sum, item) => sum + item.quantity);
  int get totalValue =>
      items.fold(0, (sum, item) => sum + item.quantity * item.unitPrice);
}

class ConsignmentDetailItem {
  final String productId;
  final String productName;
  final String unit;
  final int quantity;
  final int unitPrice;
  final DateTime expiryDate;
  final DateTime? productionDate;
  final int shelfLifeDays;

  const ConsignmentDetailItem({
    required this.productId,
    required this.productName,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
    required this.expiryDate,
    required this.shelfLifeDays,
    this.productionDate,
  });
}

class ConsignmentReceipt {
  final String businessName;
  final String? phone;
  final String? address;
  final String? footer;
  final Uint8List? logo;
  final ConsignmentDetail detail;
  const ConsignmentReceipt({
    required this.businessName,
    required this.detail,
    this.phone,
    this.address,
    this.footer,
    this.logo,
  });
}

class ConsignmentFormResult {
  final String id;
  final bool confirmed;
  const ConsignmentFormResult(this.id, this.confirmed);
}

class ConsignmentItemPreview {
  final String productId;
  final String productName;
  final String unit;
  final int quantity;
  final int unitPrice;
  final bool hasPhoto;

  const ConsignmentItemPreview({
    required this.productId,
    required this.productName,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
    this.hasPhoto = false,
  });
}

class ConsignmentSummary {
  final int totalConsignments;
  final int totalQty;
  final int totalValue;

  const ConsignmentSummary({
    required this.totalConsignments,
    required this.totalQty,
    required this.totalValue,
  });
}

class ConsignmentStoreOption {
  final String id;
  final String name;

  const ConsignmentStoreOption({required this.id, required this.name});
}

class ConsignmentProductOption {
  final String id;
  final String name;
  final String unit;
  final int stock;
  final DateTime? productionDate;
  final DateTime? expiryDate;
  final int? baseReferencePrice;
  final bool hasPhoto;

  const ConsignmentProductOption({
    required this.id,
    required this.name,
    required this.unit,
    required this.stock,
    this.productionDate,
    this.expiryDate,
    this.baseReferencePrice,
    this.hasPhoto = false,
  });
}

class ConsignmentOptions {
  final List<ConsignmentStoreOption> stores;
  final List<ConsignmentProductOption> products;

  const ConsignmentOptions({required this.stores, required this.products});
}

class ConsignmentLineInput {
  final String productId;
  final int quantity;
  final int unitPrice;
  const ConsignmentLineInput({
    required this.productId,
    required this.quantity,
    required this.unitPrice,
  });
}

class ConsignmentInput {
  final String storeId;
  final DateTime consignmentDate;
  final String? notes;
  final List<ConsignmentLineInput> items;

  const ConsignmentInput({
    required this.storeId,
    required this.consignmentDate,
    this.notes,
    required this.items,
  });
}
