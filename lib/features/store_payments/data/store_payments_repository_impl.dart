import '../../../shared/errors/app_failure.dart';
import '../../../shared/network/api_client.dart';
import '../../../utils/constants.dart';
import '../domain/store_payment.dart';

class StorePaymentsRepositoryImpl implements StorePaymentsRepository {
  final ApiClient api;
  const StorePaymentsRepositoryImpl(this.api);
  Map<String, dynamic> _map(Object? value) {
    if (value is! Map) {
      throw const AppFailure(
        'Format pembayaran tidak sesuai.',
        code: 'INVALID_RESPONSE',
        requestId: null,
      );
    }
    return Map<String, dynamic>.from(value);
  }

  StoreSettlement _settlement(Object? value) {
    final r = _map(value);
    return StoreSettlement(
      id: r['id'] as String,
      storeName: r['storeName'] as String,
      status: r['status'] as String,
      inspectionId: r['inspectionId'] as String,
      createdAt: DateTime.parse(r['createdAt'] as String),
      amount: (r['amount'] as num).toInt(),
      paid: (r['paid'] as num).toInt(),
      outstanding: (r['outstanding'] as num).toInt(),
      paymentCount: (r['paymentCount'] as num?)?.toInt() ?? 0,
      payments: [
        for (final p in (r['payments'] as List? ?? const []).map(_map))
          StorePayment(
            p['id'] as String,
            p['method'] as String,
            p['reference'] as String?,
            (p['amount'] as num).toInt(),
            DateTime.parse(p['paidAt'] as String),
          ),
      ],
    );
  }

  @override
  Future<StoreSettlementPage> list({
    String? month,
    required String status,
    required int page,
  }) async {
    final r = _map(
      await api.get(
        '${ApiConstants.storePayments}/settlements',
        query: {'status': status, 'page': page, 'limit': 20, 'month': ?month},
      ),
    );
    return StoreSettlementPage(
      (r['items'] as List).map(_settlement).toList(),
      (r['total'] as num).toInt(),
      (r['outstanding'] as num).toInt(),
      (r['page'] as num).toInt(),
    );
  }

  @override
  Future<StoreSettlement> detail(String id) async => _settlement(
    await api.get(
      '${ApiConstants.storePayments}/settlements/${Uri.encodeComponent(id)}',
    ),
  );
  @override
  Future<void> record(StorePaymentInput input, String key) async {
    await api.post(
      ApiConstants.storePayments,
      idempotencyKey: key,
      data: {
        'settlementId': input.settlementId,
        'amount': input.amount,
        'method': input.method,
        if (input.reference?.trim().isNotEmpty == true)
          'reference': input.reference!.trim(),
        if (input.paidAt != null)
          'paidAt': input.paidAt!.toUtc().toIso8601String(),
      },
    );
  }
}
