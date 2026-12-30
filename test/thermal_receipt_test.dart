import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/features/penitipan/data/services/thermal_receipt.dart';
import 'package:nivora/features/penitipan/domain/entities/consignment.dart';

void main() {
  final date = DateTime(2026, 12, 29);
  final receipt = ConsignmentReceipt(
    businessName: 'Usaha dengan nama yang cukup panjang untuk dicetak',
    detail: ConsignmentDetail(
      id: '1',
      documentNo: 'PTP-WS000004-000001',
      storeId: '2',
      storeName: 'Toko Berkah',
      status: 'confirmed',
      consignmentDate: date,
      items: [
        ConsignmentDetailItem(
          productId: '3',
          productName: 'Es cincau',
          unit: 'pcs',
          quantity: 4,
          unitPrice: 5000,
          expiryDate: date,
          shelfLifeDays: 7,
        ),
      ],
    ),
  );

  for (final width in [58, 80]) {
    test('receipt fits the $width mm character grid', () {
      final bytes = ThermalReceipt.encode(receipt, paperWidth: width);
      expect(bytes.take(2), [27, 64]);
      final lines = ascii.decode(bytes.skip(2).toList()).split('\n');
      final columns = width == 58 ? 32 : 48;
      expect(lines.every((line) => line.length <= columns), isTrue);
      final labels = lines.singleWhere(
        (line) => line.contains('Pihak Titipan'),
      );
      expect(labels.indexOf('Pihak Toko'), greaterThanOrEqualTo(columns ~/ 2));
    });
  }
}
