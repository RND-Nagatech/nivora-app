import '../../../printer/domain/thermal_payload.dart';

import '../entities/consignment.dart';

/// Device-side actions for a confirmed consignment receipt.
abstract interface class ConsignmentReceiptFiles {
  Future<bool> save(ConsignmentReceipt receipt);
  Future<void> share(ConsignmentReceipt receipt);
  Future<void> print(ConsignmentReceipt receipt);
  Future<ThermalSendResult> printBluetooth(
    ConsignmentReceipt receipt, {
    bool textOnly = false,
  });
}
