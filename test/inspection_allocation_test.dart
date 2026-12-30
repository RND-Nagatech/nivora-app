import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/features/inspections/domain/inspection.dart';

void main() {
  final batch = InspectionBatch(
    id: 'batch',
    storeId: 'store',
    storeName: 'Toko',
    productId: 'product',
    name: 'Produk',
    unit: 'pcs',
    consignmentId: 'consignment',
    today: '2026-12-29',
    available: 1,
    unitPrice: 8000,
    version: 1,
    expiryDate: DateTime.utc(2027, 1, 5),
  );

  test('one sold unit leaves no capacity for other allocations', () {
    const allocation = InspectionAllocation(sold: 1);
    expect(allocation.maxFor(batch, allocation.sold), 1);
    expect(allocation.maxFor(batch, allocation.returned), 0);
    expect(allocation.maxFor(batch, allocation.destroyed), 0);
    expect(allocation.maxFor(batch, allocation.variance), 0);
    expect(allocation.validate(batch), isNull);
    expect(allocation.copyWith(returned: 1).validate(batch), isNotNull);
  });

  test('capacity is released when an allocation is reduced', () {
    const allocation = InspectionAllocation();
    expect(allocation.maxFor(batch, allocation.returned), 1);
  });
}
