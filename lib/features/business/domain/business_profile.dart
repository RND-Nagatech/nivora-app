import 'dart:typed_data';

import '../../../utils/media_limits.dart';

class BusinessProfile {
  final String id;
  final String name;
  final String type;
  final String address;
  final String receiptName;
  final String receiptPhone;
  final String receiptAddress;
  final String receiptFooter;
  final String? logoImage;
  final int maxMediaMb;
  const BusinessProfile({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.receiptName,
    required this.receiptPhone,
    required this.receiptAddress,
    required this.receiptFooter,
    this.logoImage,
    this.maxMediaMb = kDefaultMaxMediaMb,
  });
}

abstract class BusinessRepository {
  Future<BusinessProfile?> current();
  Future<BusinessProfile> update({
    required String name,
    required String type,
    required String address,
  });
  Future<BusinessProfile> updateReceipt({
    required String displayName,
    required String phone,
    required String address,
    required String footerText,
  });
  Future<Uint8List?> logo();
  Future<BusinessProfile> uploadLogo(Uint8List bytes, String filename);
  Future<BusinessProfile> removeLogo();
}
