class Reminder {
  final String id;
  final String type;
  final String storeName;
  final String? productName;
  final String? storeId;
  final int? quantity;
  final DateTime scheduledAt;
  const Reminder({
    required this.id,
    required this.type,
    required this.storeName,
    required this.scheduledAt,
    this.productName,
    this.storeId,
    this.quantity,
  });
}

abstract interface class RemindersRepository {
  Future<List<Reminder>> list();
}
