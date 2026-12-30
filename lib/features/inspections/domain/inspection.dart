import 'dart:typed_data';

enum InspectionMode { sales, withdrawal }

enum InspectionListView { stores, batches, returns, completed }

enum ExpiryFilter { all, tomorrow, today, overdue }

class InspectionStore {
  final String id, name;
  final int batches, quantity;
  final String? photoProductId;
  final bool hasPhoto;
  const InspectionStore(
    this.id,
    this.name,
    this.batches,
    this.quantity, {
    this.photoProductId,
    this.hasPhoto = false,
  });
}

class InspectionBatch {
  final String id,
      storeId,
      storeName,
      productId,
      name,
      unit,
      consignmentId,
      today;
  final int available, unitPrice, version;
  final bool hasPhoto;
  final DateTime expiryDate;
  const InspectionBatch({
    required this.id,
    required this.storeId,
    required this.storeName,
    required this.productId,
    required this.name,
    required this.unit,
    required this.consignmentId,
    required this.today,
    required this.available,
    required this.unitPrice,
    required this.version,
    required this.expiryDate,
    this.hasPhoto = false,
  });
  String get expiryDay => expiryDate.toUtc().toIso8601String().substring(0, 10);
  bool get expired => expiryDay.compareTo(today) < 0;
  int get daysLeft =>
      DateTime.parse(expiryDay).difference(DateTime.parse(today)).inDays;
}

class InspectionReturn {
  final String id, name, storeName, unit, inspectionId;
  final String? productId;
  final bool hasPhoto;
  final int quantity;
  final bool canRestock;
  const InspectionReturn({
    required this.id,
    required this.name,
    required this.storeName,
    required this.unit,
    required this.inspectionId,
    required this.quantity,
    required this.canRestock,
    this.productId,
    this.hasPhoto = false,
  });
}

class InspectionPageData {
  final List<InspectionStore> stores;
  final List<InspectionBatch> batches;
  final List<InspectionReturn> returns;
  final List<InspectionHistoryEntry> history;
  final int total, page;
  final bool workspaceReady;
  const InspectionPageData({
    this.stores = const [],
    this.batches = const [],
    this.returns = const [],
    this.history = const [],
    this.total = 0,
    this.page = 1,
    this.workspaceReady = true,
  });
  int get length =>
      stores.length + batches.length + returns.length + history.length;
}

class InspectionQuery {
  final InspectionListView view;
  final ExpiryFilter expiry;
  final String? storeId;
  final String search;
  const InspectionQuery({
    required this.view,
    this.expiry = ExpiryFilter.all,
    this.storeId,
    this.search = '',
  });
}

class InspectionAllocation {
  final int sold, returned, destroyed, variance;
  final String reason, notes;
  const InspectionAllocation({
    this.sold = 0,
    this.returned = 0,
    this.destroyed = 0,
    this.variance = 0,
    this.reason = '',
    this.notes = '',
  });
  int get processed => sold + returned + destroyed + variance;
  int remaining(InspectionBatch batch) => batch.available - processed;
  int maxFor(InspectionBatch batch, int current) =>
      (remaining(batch) + current).clamp(0, batch.available);
  String? validate(InspectionBatch batch) {
    if ([sold, returned, destroyed, variance].any((q) => q < 0) ||
        remaining(batch) < 0) {
      return 'Jumlah yang diproses melebihi saldo batch.';
    }
    if (destroyed > 0 && reason.trim().isEmpty) {
      return 'Pilih alasan pemusnahan barang.';
    }
    if (variance > 0 && notes.trim().isEmpty) {
      return 'Isi catatan untuk selisih barang.';
    }
    return null;
  }

  InspectionAllocation copyWith({
    int? sold,
    int? returned,
    int? destroyed,
    int? variance,
    String? reason,
    String? notes,
  }) => InspectionAllocation(
    sold: sold ?? this.sold,
    returned: returned ?? this.returned,
    destroyed: destroyed ?? this.destroyed,
    variance: variance ?? this.variance,
    reason: reason ?? this.reason,
    notes: notes ?? this.notes,
  );
}

class InspectionSubmission {
  final InspectionBatch batch;
  final InspectionAllocation allocation;
  final String key;
  const InspectionSubmission(this.batch, this.allocation, this.key);
}

class InspectionHistoryEntry {
  final String id, documentNo, storeName, storeId;
  final DateTime inspectionDate;
  final int itemCount, totalBill;
  final bool hasPhoto;
  const InspectionHistoryEntry({
    required this.id,
    required this.documentNo,
    required this.storeName,
    required this.storeId,
    required this.inspectionDate,
    required this.itemCount,
    required this.totalBill,
    this.hasPhoto = false,
  });
}

class InspectionReceiptItem {
  final String productName, unit;
  final int qtyBefore, sold, remainAtStore, returned, destroyed, variance;
  final int unitPrice;
  final String? destructionReason, notes;
  const InspectionReceiptItem({
    required this.productName,
    required this.unit,
    required this.qtyBefore,
    required this.sold,
    required this.remainAtStore,
    required this.returned,
    required this.destroyed,
    required this.variance,
    required this.unitPrice,
    this.destructionReason,
    this.notes,
  });
}

class InspectionReceipt {
  final String businessName, documentNo, storeName;
  final String? phone, address, footer;
  final Uint8List? logo;
  final DateTime inspectionDate;
  final List<InspectionReceiptItem> items;
  final int totalBill;
  const InspectionReceipt({
    required this.businessName,
    required this.documentNo,
    required this.storeName,
    required this.inspectionDate,
    required this.items,
    required this.totalBill,
    this.phone,
    this.address,
    this.footer,
    this.logo,
  });
}

abstract interface class InspectionsRepository {
  Future<InspectionPageData> list(InspectionQuery query, int page);
  Future<InspectionBatch> batch(String id);
  Future<String> submit(InspectionSubmission submission);
  Future<InspectionReceipt> receipt(String id);
  Future<void> receive(String id, {required bool discard, String? reason});
}
