import '../entities/consignment.dart';

/// Device-side actions for a confirmed consignment receipt.
abstract interface class ConsignmentReceiptFiles {
  Future<bool> save(ConsignmentReceipt receipt);
  Future<void> share(ConsignmentReceipt receipt);
  Future<void> print(ConsignmentReceipt receipt);
  Future<void> printBluetooth(ConsignmentReceipt receipt);
}
