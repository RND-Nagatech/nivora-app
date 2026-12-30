import 'dart:typed_data';

import '../../../subscriptions/data/subscription_feature_access.dart';
import '../../domain/entities/consignment.dart';
import '../../domain/repositories/consignments_repository.dart';
import '../datasources/consignments_remote_source.dart';

class ConsignmentsRepositoryImpl implements ConsignmentsRepository {
  final ConsignmentsRemoteSource remote;
  final SubscriptionFeatureAccess? access;
  const ConsignmentsRepositoryImpl(this.remote, {this.access});

  @override
  Future<ConsignmentListResult> list({
    String status = 'all',
    List<String> storeIds = const [],
    List<String> productIds = const [],
    DateTime? fromDate,
    DateTime? toDate,
    String search = '',
    int page = 1,
  }) async {
    final response = await remote.list(
      status: status,
      storeIds: storeIds,
      productIds: productIds,
      fromDate: fromDate,
      toDate: toDate,
      search: search,
      page: page,
    );
    if (response is! Map) {
      throw const FormatException('Respons penitipan tidak valid.');
    }
    final map = response.cast<String, dynamic>();
    final rawItems = map['items'];
    final rawSummary = map['summary'];
    if (rawItems is! List ||
        rawSummary is! Map ||
        map['workspaceReady'] is! bool) {
      throw const FormatException('Ringkasan penitipan tidak valid.');
    }
    final items = rawItems.whereType<Map>().map((row) {
      final value = row.cast<String, dynamic>();
      final dateOnly = value['consignmentDate']?.toString() ?? '';
      final rawFirst = value['firstItem'];
      final first = rawFirst is Map ? rawFirst.cast<String, dynamic>() : null;
      return Consignment(
        id: value['_id']?.toString() ?? '',
        documentNo: value['documentNo']?.toString() ?? '',
        storeId: value['storeId']?.toString() ?? '',
        storeNameSnapshot: value['storeNameSnapshot']?.toString() ?? '',
        consignmentDate: dateOnly,
        status: value['status']?.toString() ?? 'draft',
        itemCount: value['itemCount'] is int
            ? value['itemCount'] as int
            : int.tryParse('${value['itemCount']}') ?? 0,
        totalQty: value['totalQty'] is int
            ? value['totalQty'] as int
            : int.tryParse('${value['totalQty']}') ?? 0,
        totalValue: value['totalValue'] is int
            ? value['totalValue'] as int
            : int.tryParse('${value['totalValue']}') ?? 0,
        nearestExpiry: value['nearestExpiry']?.toString(),
        firstItem: first == null
            ? null
            : ConsignmentItemPreview(
                productId: first['productId']?.toString() ?? '',
                productName: first['productNameSnapshot']?.toString() ?? '',
                unit: first['unitSnapshot']?.toString() ?? '',
                quantity: _integer(first['qtyPlaced']),
                unitPrice: _integer(first['unitPriceSnapshot']),
                hasPhoto: first['hasPhoto'] == true,
              ),
      );
    }).toList();
    final summary = rawSummary.cast<String, dynamic>();
    if (!summary.containsKey('totalConsignments') ||
        !summary.containsKey('totalQty') ||
        !summary.containsKey('totalValue')) {
      throw const FormatException('Ringkasan penitipan tidak lengkap.');
    }
    return ConsignmentListResult(
      workspaceReady: map['workspaceReady'] == true,
      items: items,
      total: map['total'] is int
          ? map['total'] as int
          : int.tryParse('${map['total']}') ?? 0,
      page: map['page'] is int
          ? map['page'] as int
          : int.tryParse('${map['page']}') ?? 1,
      limit: map['limit'] is int
          ? map['limit'] as int
          : int.tryParse('${map['limit']}') ?? 20,
      summary: ConsignmentSummary(
        totalConsignments: _integer(summary['totalConsignments']),
        totalQty: _integer(summary['totalQty']),
        totalValue: _integer(summary['totalValue']),
      ),
    );
  }

  @override
  Future<ConsignmentOptions> options({String? storeId, DateTime? asOf}) async {
    final response = await remote.options(storeId: storeId, asOf: asOf);
    if (response is! Map) {
      throw const FormatException('Opsi penitipan tidak valid.');
    }
    final map = response.cast<String, dynamic>();
    final stores = map['stores'];
    final products = map['products'];
    if (stores is! List || products is! List) {
      throw const FormatException('Pilihan toko/produk tidak valid.');
    }
    return ConsignmentOptions(
      stores: stores.whereType<Map>().map((row) {
        final item = row.cast<String, dynamic>();
        return ConsignmentStoreOption(
          id: item['_id']?.toString() ?? '',
          name: item['name']?.toString() ?? '',
        );
      }).toList(),
      products: products.whereType<Map>().map((row) {
        final item = row.cast<String, dynamic>();
        return ConsignmentProductOption(
          id: item['_id']?.toString() ?? '',
          name: item['name']?.toString() ?? '',
          unit: item['unit']?.toString() ?? '',
          stock: _integer(item['ownerAvailableQty']),
          productionDate: _dateOnly(item['productionDate']),
          expiryDate: _dateOnly(item['expiryDate']),
          baseReferencePrice: item['baseReferencePrice'] == null
              ? null
              : _integer(item['baseReferencePrice']),
          hasPhoto: item['hasPhoto'] == true,
        );
      }).toList(),
    );
  }

  @override
  Future<String> create(
    ConsignmentInput input, {
    required bool confirm,
    required String operationKey,
  }) async {
    final response = await remote.create({
      'storeId': input.storeId,
      'consignmentDate': _dateTime(input.consignmentDate),
      if (input.notes != null && input.notes!.trim().isNotEmpty)
        'notes': input.notes!.trim(),
      'mode': confirm ? 'confirmed' : 'draft',
      'items': input.items
          .map(
            (item) => {
              'productId': item.productId,
              'qty': item.quantity,
              'unitPrice': item.unitPrice,
            },
          )
          .toList(),
    }, operationKey);
    if (response is! Map || response['_id'] is! String) {
      throw const FormatException(
        'Penitipan tersimpan tanpa identitas yang valid.',
      );
    }
    return response['_id'] as String;
  }

  @override
  Future<ConsignmentDetail> get(String id) async =>
      _detail(await remote.get(id));

  @override
  Future<ConsignmentDetail> updateDraft(
    String id,
    ConsignmentInput input,
  ) async => _detail(await remote.updateDraft(id, _inputBody(input)));

  @override
  Future<ConsignmentDetail> voidConsignment(
    String id,
    String reason,
    String? notes,
  ) async => _detail(await remote.voidConsignment(id, reason, notes));

  @override
  Future<ConsignmentReceipt> receipt(String id) async {
    final response = await remote.receipt(id);
    if (response is! Map || response['businessName'] is! String) {
      throw const FormatException('Bukti penitipan tidak valid.');
    }
    Uint8List? logo;
    if (response['logoImage'] is String &&
        (response['logoImage'] as String).isNotEmpty &&
        (access == null || await access!.can('workspaceLogo'))) {
      logo = Uint8List.fromList(await remote.workspaceLogo());
    }
    return ConsignmentReceipt(
      businessName: response['businessName'] as String,
      phone: response['receiptPhone'] as String?,
      address: response['receiptAddress'] as String?,
      footer: response['receiptFooter'] as String?,
      logo: logo,
      detail: _detail(response),
    );
  }

  @override
  Future<ConsignmentStoreOption> createStore(String name) async {
    final response = await remote.createStore(name);
    if (response is! Map ||
        response['_id'] is! String ||
        response['name'] is! String) {
      throw const FormatException('Toko tersimpan tanpa identitas yang valid.');
    }
    return ConsignmentStoreOption(
      id: response['_id'] as String,
      name: response['name'] as String,
    );
  }

  static ConsignmentDetail _detail(Object? response) {
    if (response is! Map ||
        response['_id'] is! String ||
        response['items'] is! List) {
      throw const FormatException('Detail penitipan tidak valid.');
    }
    final value = response.cast<String, dynamic>();
    final date = DateTime.tryParse('${value['consignmentDate']}');
    if (date == null) {
      throw const FormatException('Tanggal penitipan tidak valid.');
    }
    final items = <ConsignmentDetailItem>[];
    for (final raw in value['items'] as List) {
      if (raw is! Map) {
        throw const FormatException('Item penitipan tidak valid.');
      }
      final item = raw.cast<String, dynamic>();
      final expiry = DateTime.tryParse('${item['expiryDate']}');
      if (expiry == null) {
        throw const FormatException('Tanggal kedaluwarsa tidak valid.');
      }
      items.add(
        ConsignmentDetailItem(
          productId: '${item['productId']}',
          productName: '${item['productNameSnapshot']}',
          unit: '${item['unitSnapshot']}',
          quantity: _integer(item['qtyPlaced']),
          unitPrice: _integer(item['unitPriceSnapshot']),
          expiryDate: expiry,
          productionDate: item['productionDate'] == null
              ? null
              : DateTime.tryParse('${item['productionDate']}'),
          shelfLifeDays: _integer(item['shelfLifeDaysSnapshot']),
        ),
      );
    }
    return ConsignmentDetail(
      id: value['_id'] as String,
      documentNo: '${value['documentNo']}',
      storeId: '${value['storeId']}',
      storeName: '${value['storeNameSnapshot']}',
      status: '${value['status']}',
      consignmentDate: date,
      items: items,
      notes: value['notes']?.toString(),
      voidReason: value['voidReason']?.toString(),
      storeMapsUrl:
          value['storeMapsUrl'] is String &&
              (value['storeMapsUrl'] as String).isNotEmpty
          ? value['storeMapsUrl'] as String
          : null,
      voidable: value['voidable'] is bool ? value['voidable'] as bool : true,
      storeHasPhoto: value['storeHasPhoto'] == true,
    );
  }

  static Map<String, Object?> _inputBody(ConsignmentInput input) => {
    'storeId': input.storeId,
    'consignmentDate': _dateTime(input.consignmentDate),
    if (input.notes != null && input.notes!.trim().isNotEmpty)
      'notes': input.notes!.trim(),
    'items': input.items
        .map(
          (item) => {
            'productId': item.productId,
            'qty': item.quantity,
            'unitPrice': item.unitPrice,
          },
        )
        .toList(),
  };

  @override
  Future<void> confirm(String id, {required String operationKey}) async {
    await remote.confirm(id, operationKey);
  }

  @override
  Future<List<int>> photo(String productId) => remote.photo(productId);

  static DateTime? _dateOnly(Object? value) {
    final date = value is String ? DateTime.tryParse(value) : null;
    return date == null ? null : DateTime(date.year, date.month, date.day);
  }

  static int _integer(Object? value) =>
      value is int ? value : int.tryParse('$value') ?? 0;

  static String _dateTime(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day).toIso8601String();
}
