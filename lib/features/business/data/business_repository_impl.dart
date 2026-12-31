import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../shared/network/api_client.dart';
import '../../subscriptions/data/subscription_feature_access.dart';
import '../../../utils/constants.dart';
import '../../../utils/media_limits.dart';
import '../domain/business_profile.dart';

class BusinessRepositoryImpl implements BusinessRepository {
  final ApiClient api;
  final SubscriptionFeatureAccess? access;
  const BusinessRepositoryImpl(this.api, {this.access});

  BusinessProfile _parse(Object? value, {int? maxMediaMb}) {
    final row = Map<String, dynamic>.from(value as Map);
    final receipt = row['receiptProfile'] is Map
        ? Map<String, dynamic>.from(row['receiptProfile'] as Map)
        : <String, dynamic>{};
    return BusinessProfile(
      id: row['_id'] as String,
      name: row['businessName'] as String,
      type: row['businessType'] as String? ?? '',
      address: row['address'] as String? ?? '',
      receiptName:
          receipt['displayName'] as String? ?? row['businessName'] as String,
      receiptPhone: receipt['phone'] as String? ?? '',
      receiptAddress: receipt['address'] as String? ?? '',
      receiptFooter: receipt['footerText'] as String? ?? '',
      logoImage: row['logoImage'] as String?,
      maxMediaMb: maxMediaMb ?? kDefaultMaxMediaMb,
    );
  }

  @override
  Future<BusinessProfile?> current() async {
    final response = Map<String, dynamic>.from(
      await api.get('${ApiConstants.workspaces}/current') as Map,
    );
    if (response['workspace'] == null) return null;
    final maxMediaMb = response['mediaMaxSizeMb'];
    return _parse(
      response['workspace'],
      maxMediaMb: maxMediaMb is int && maxMediaMb > 0
          ? maxMediaMb
          : kDefaultMaxMediaMb,
    );
  }

  @override
  Future<BusinessProfile> update({
    required String name,
    required String type,
    required String address,
  }) async {
    final response = Map<String, dynamic>.from(
      await api.patch(
            '${ApiConstants.workspaces}/current',
            data: {
              'businessName': name,
              'businessType': type,
              'address': address,
            },
          )
          as Map,
    );
    return _parse(response['workspace']);
  }

  @override
  Future<BusinessProfile> updateReceipt({
    required String displayName,
    required String phone,
    required String address,
    required String footerText,
  }) async {
    final response = Map<String, dynamic>.from(
      await api.patch(
            '${ApiConstants.workspaces}/current/receipt',
            data: {
              'displayName': displayName,
              'phone': phone,
              'address': address,
              'footerText': footerText,
            },
          )
          as Map,
    );
    return _parse(response['workspace']);
  }

  @override
  Future<Uint8List?> logo() async {
    if (access != null && !await access!.can('workspaceLogo')) return null;
    final profile = await current();
    if (profile?.logoImage == null) return null;
    return Uint8List.fromList(
      await api.getBytes('${ApiConstants.workspaces}/current/logo'),
    );
  }

  @override
  Future<BusinessProfile> uploadLogo(Uint8List bytes, String filename) async {
    final type = filename.toLowerCase().endsWith('.png')
        ? DioMediaType('image', 'png')
        : DioMediaType('image', 'jpeg');
    final form = FormData.fromMap({
      'logo': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: type,
      ),
    });
    final response = Map<String, dynamic>.from(
      await api.post('${ApiConstants.workspaces}/current/logo', data: form)
          as Map,
    );
    return _parse(response['workspace']);
  }

  @override
  Future<BusinessProfile> removeLogo() async {
    final response = Map<String, dynamic>.from(
      await api.delete('${ApiConstants.workspaces}/current/logo') as Map,
    );
    return _parse(response['workspace']);
  }
}
