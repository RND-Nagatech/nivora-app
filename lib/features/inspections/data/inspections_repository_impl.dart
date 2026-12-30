import 'dart:typed_data';

import '../../../shared/network/api_client.dart';
import '../../../shared/errors/app_failure.dart';
import '../../subscriptions/data/subscription_feature_access.dart';
import '../../../utils/constants.dart';
import '../domain/inspection.dart';

class InspectionsRepositoryImpl implements InspectionsRepository {
  final ApiClient api;
  final SubscriptionFeatureAccess? access;
  const InspectionsRepositoryImpl(this.api, {this.access});
  Map<String, dynamic> _map(Object? value) {
    if (value is! Map) {
      throw const AppFailure(
        'Format hasil pengecekan tidak sesuai.',
        code: 'INVALID_RESPONSE',
      );
    }
    return Map<String, dynamic>.from(value);
  }

  InspectionBatch _batch(Map<String, dynamic> r, String today) =>
      InspectionBatch(
        id: r['id'] as String,
        storeId: r['storeId'] as String,
        storeName: r['storeName'] as String,
        productId: r['productId'] as String,
        hasPhoto: r['hasPhoto'] == true,
        name: r['name'] as String,
        unit: r['unit'] as String,
        consignmentId: r['consignmentId'] as String,
        today: today,
        available: (r['available'] as num).toInt(),
        unitPrice: (r['unitPrice'] as num).toInt(),
        version: (r['version'] as num).toInt(),
        expiryDate: DateTime.parse(r['expiryDate'] as String),
      );
  @override
  Future<InspectionPageData> list(InspectionQuery query, int page) async {
    final name = query.view.name;
    final data = _map(
      await api.get(
        '${ApiConstants.inspections}/$name',
        query: {
          'page': page,
          'limit': 20,
          'expiry': query.expiry.name,
          if (query.storeId != null) 'storeId': query.storeId,
          if (query.search.isNotEmpty) 'search': query.search,
        },
      ),
    );
    final rows = (data['items'] as List).map(_map).toList();
    return InspectionPageData(
      stores: query.view == InspectionListView.stores
          ? rows
                .map(
                  (r) => InspectionStore(
                    r['id'] as String,
                    r['name'] as String,
                    (r['batches'] as num).toInt(),
                    (r['quantity'] as num).toInt(),
                    photoProductId: r['photoProductId'] as String?,
                    hasPhoto: r['hasPhoto'] == true,
                  ),
                )
                .toList()
          : const [],
      batches: query.view == InspectionListView.batches
          ? rows.map((r) => _batch(r, data['today'] as String)).toList()
          : const [],
      returns: query.view == InspectionListView.returns
          ? rows
                .map(
                  (r) => InspectionReturn(
                    id: r['id'] as String,
                    productId: r['productId'] as String?,
                    hasPhoto: r['hasPhoto'] == true,
                    name: r['name'] as String,
                    storeName: r['storeName'] as String,
                    unit: r['unit'] as String,
                    inspectionId: r['inspectionId'] as String,
                    quantity: (r['quantity'] as num).toInt(),
                    canRestock: r['canRestock'] == true,
                  ),
                )
                .toList()
          : const [],
      history: query.view == InspectionListView.completed
          ? rows
                .map(
                  (r) => InspectionHistoryEntry(
                    id: r['id'] as String,
                    documentNo: r['documentNo'] as String,
                    storeName: r['storeName'] as String? ?? '',
                    storeId: r['storeId'] as String? ?? '',
                    inspectionDate: DateTime.parse(
                      r['inspectionDate'] as String,
                    ),
                    itemCount: (r['itemCount'] as num).toInt(),
                    totalBill: (r['totalBill'] as num).toInt(),
                    hasPhoto: r['hasPhoto'] == true,
                  ),
                )
                .toList()
          : const [],
      total: (data['total'] as num).toInt(),
      page: page,
      workspaceReady: data['workspaceReady'] == true,
    );
  }

  @override
  Future<InspectionReceipt> receipt(String id) async {
    final data = _map(
      await api.get(
        '${ApiConstants.inspections}/${Uri.encodeComponent(id)}/receipt',
      ),
    );
    final rows = (data['items'] as List).map(_map).toList();
    Uint8List? logo;
    if (data['logoImage'] is String &&
        (data['logoImage'] as String).isNotEmpty &&
        (access == null || await access!.can('workspaceLogo'))) {
      logo = Uint8List.fromList(
        await api.getBytes('${ApiConstants.workspaces}/current/logo'),
      );
    }
    return InspectionReceipt(
      businessName: data['businessName'] as String,
      documentNo: data['documentNo'] as String,
      storeName: data['storeName'] as String? ?? '',
      inspectionDate: DateTime.parse(data['inspectionDate'] as String),
      phone: data['receiptPhone'] as String?,
      address: data['receiptAddress'] as String?,
      footer: data['receiptFooter'] as String?,
      logo: logo,
      items: rows
          .map(
            (r) => InspectionReceiptItem(
              productName: r['productName'] as String,
              unit: r['unit'] as String,
              qtyBefore: (r['qtyBefore'] as num).toInt(),
              sold: (r['sold'] as num).toInt(),
              remainAtStore: (r['remainAtStore'] as num).toInt(),
              returned: (r['returned'] as num).toInt(),
              destroyed: (r['destroyed'] as num).toInt(),
              variance: (r['variance'] as num).toInt(),
              unitPrice: (r['unitPrice'] as num).toInt(),
              destructionReason: r['destructionReason'] as String?,
              notes: r['notes'] as String?,
            ),
          )
          .toList(),
      totalBill: (data['totalBill'] as num).toInt(),
    );
  }

  @override
  Future<InspectionBatch> batch(String id) async {
    final data = _map(
      await api.get(
        '${ApiConstants.inspections}/batches/${Uri.encodeComponent(id)}',
      ),
    );
    return _batch(data, data['today'] as String);
  }

  @override
  Future<String> submit(InspectionSubmission submission) async {
    final batch = submission.batch;
    final a = submission.allocation;
    final result = _map(
      await api.post(
        ApiConstants.inspections,
        idempotencyKey: submission.key,
        data: {
          'storeId': batch.storeId,
          'items': [
            {
              'batchId': batch.id,
              'version': batch.version,
              'sold': a.sold,
              'remaining': a.remaining(batch),
              'returned': a.returned,
              'destroyed': a.destroyed,
              'variance': a.variance,
              if (a.reason.trim().isNotEmpty)
                'destructionReason': a.reason.trim(),
              if (a.notes.trim().isNotEmpty) 'notes': a.notes.trim(),
            },
          ],
        },
      ),
    );
    return result['id'] as String;
  }

  @override
  Future<void> receive(
    String id, {
    required bool discard,
    String? reason,
  }) async {
    await api.post(
      '${ApiConstants.inspections}/returns/${Uri.encodeComponent(id)}/receive',
      data: {
        'disposition': discard ? 'discard' : 'restock',
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
  }
}
