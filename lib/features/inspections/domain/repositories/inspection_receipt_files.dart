import '../inspection.dart';

/// Device-side actions for a confirmed inspection (hasil pengecekan) receipt.
abstract interface class InspectionReceiptFiles {
  Future<bool> save(InspectionReceipt receipt);
  Future<void> share(InspectionReceipt receipt);
  Future<void> print(InspectionReceipt receipt);
  Future<void> printBluetooth(InspectionReceipt receipt);
}
