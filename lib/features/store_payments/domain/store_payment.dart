class StoreSettlement {
  final String id, storeName, status, inspectionId;
  final DateTime createdAt;
  final int amount, paid, outstanding;
  final List<StorePayment> payments;
  final int paymentCount;
  const StoreSettlement({
    required this.id,
    required this.storeName,
    required this.status,
    required this.inspectionId,
    required this.createdAt,
    required this.amount,
    required this.paid,
    required this.outstanding,
    this.payments = const [],
    this.paymentCount = 0,
  });
}

class StorePayment {
  final String id, method;
  final String? reference;
  final int amount;
  final DateTime paidAt;
  const StorePayment(
    this.id,
    this.method,
    this.reference,
    this.amount,
    this.paidAt,
  );
}

class StoreSettlementPage {
  final List<StoreSettlement> items;
  final int total, outstanding, page;
  const StoreSettlementPage(
    this.items,
    this.total,
    this.outstanding,
    this.page,
  );
}

class StorePaymentInput {
  final String settlementId, method;
  final int amount;
  final String? reference;
  final DateTime? paidAt;
  const StorePaymentInput(
    this.settlementId,
    this.amount,
    this.method,
    this.reference,
    this.paidAt,
  );
}

abstract interface class StorePaymentsRepository {
  Future<StoreSettlementPage> list({
    String? month,
    required String status,
    required int page,
  });
  Future<StoreSettlement> detail(String id);
  Future<void> record(StorePaymentInput input, String key);
}
