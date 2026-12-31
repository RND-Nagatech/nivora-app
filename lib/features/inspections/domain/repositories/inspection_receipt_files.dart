import '../../../printer/domain/thermal_payload.dart';

import '../inspection.dart';

/// Device-side actions for a confirmed inspection (hasil pengecekan) receipt.
abstract interface class InspectionReceiptFiles {
  Future<bool> save(InspectionReceipt receipt);
  Future<void> share(InspectionReceipt receipt);
  Future<void> print(InspectionReceipt receipt);
  Future<ThermalSendResult> printBluetooth(
    InspectionReceipt receipt, {
    bool textOnly = false,
  });
}
