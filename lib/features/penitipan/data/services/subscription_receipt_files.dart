import '../../../subscriptions/data/subscription_feature_access.dart';
import '../../domain/entities/consignment.dart';
import '../../domain/repositories/consignment_receipt_files.dart';

class SubscriptionReceiptFiles implements ConsignmentReceiptFiles {
  final SubscriptionFeatureAccess access;
  final ConsignmentReceiptFiles files;
  const SubscriptionReceiptFiles(this.access, this.files);
  @override
  Future<bool> save(ConsignmentReceipt receipt) async {
    await access.require('printing');
    return files.save(receipt);
  }

  @override
  Future<void> share(ConsignmentReceipt receipt) async {
    await access.require('printing');
    await files.share(receipt);
  }

  @override
  Future<void> printBluetooth(ConsignmentReceipt receipt) async {
    await access.require('printing');
    await files.printBluetooth(receipt);
  }

  @override
  Future<void> print(ConsignmentReceipt receipt) async {
    await access.require('printing');
    await files.print(receipt);
  }
}
