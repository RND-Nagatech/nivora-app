import '../../../subscriptions/data/subscription_feature_access.dart';
import '../../domain/inspection.dart';
import '../../domain/repositories/inspection_receipt_files.dart';

class SubscriptionInspectionReceiptFiles implements InspectionReceiptFiles {
  final SubscriptionFeatureAccess access;
  final InspectionReceiptFiles files;
  const SubscriptionInspectionReceiptFiles(this.access, this.files);

  @override
  Future<bool> save(InspectionReceipt receipt) async {
    await access.require('printing');
    return files.save(receipt);
  }

  @override
  Future<void> share(InspectionReceipt receipt) async {
    await access.require('printing');
    await files.share(receipt);
  }

  @override
  Future<void> printBluetooth(InspectionReceipt receipt) async {
    await access.require('printing');
    await files.printBluetooth(receipt);
  }

  @override
  Future<void> print(InspectionReceipt receipt) async {
    await access.require('printing');
    await files.print(receipt);
  }
}
