import 'package:dio/dio.dart';
import '../shared/network/api_client.dart';
import '../shared/network/api_config.dart';
import '../shared/network/token_store.dart';

/// Local fixtures for the public showcase. No request can leave this client.
class DemoApiClient extends ApiClient {
  DemoApiClient()
    : super(
        Dio(),
        const ApiConfig(
          rawBaseUrl: 'http://localhost:3200',
          releaseMode: false,
        ),
        _DemoTokenStore(),
      );

  final List<Map<String, dynamic>> products = [
    {
      '_id': 'PRD-001',
      'name': 'Es Cincau Original',
      'sku': 'CIN-001',
      'unit': 'pcs',
      'defaultShelfLifeDays': 7,
      'productionDate': DateTime.now().toIso8601String(),
      'expiryDate': DateTime.now()
          .add(const Duration(days: 7))
          .toIso8601String(),
      'ownerAvailableQty': 120,
      'baseReferencePrice': 8000,
      'status': 'active',
    },
    {
      '_id': 'PRD-002',
      'name': 'Kue Kering Cokelat',
      'sku': 'KUE-002',
      'unit': 'pcs',
      'defaultShelfLifeDays': 30,
      'productionDate': DateTime.now().toIso8601String(),
      'expiryDate': DateTime.now()
          .add(const Duration(days: 30))
          .toIso8601String(),
      'ownerAvailableQty': 85,
      'baseReferencePrice': 12000,
      'status': 'active',
    },
    {
      '_id': 'PRD-003',
      'name': 'Jus Jeruk Botol',
      'sku': 'JUS-003',
      'unit': 'botol',
      'defaultShelfLifeDays': 14,
      'productionDate': DateTime.now().toIso8601String(),
      'expiryDate': DateTime.now()
          .add(const Duration(days: 14))
          .toIso8601String(),
      'ownerAvailableQty': 60,
      'baseReferencePrice': 6000,
      'status': 'active',
    },
  ];
  final Map<String, List<int>> _photos = {};
  final Map<String, dynamic> workspace = {
    '_id': 'WS-DEMO-001',
    'businessName': 'Usaha Es Cincau',
    'businessType': 'Makanan dan minuman',
    'address': 'Bandung',
    'receiptProfile': {
      'displayName': 'Usaha Es Cincau',
      'phone': '',
      'address': 'Bandung',
      'footerText': 'Terima kasih',
    },
  };
  final List<Map<String, dynamic>> consignments = [
    {
      '_id': 'PTP-DEMO-001',
      'documentNo': 'PTP-DEMO-001',
      'storeId': 'TOK-001',
      'storeNameSnapshot': 'Toko Berkah',
      'consignmentDate': DateTime.now().toIso8601String(),
      'status': 'confirmed',
      'itemCount': 1,
      'totalQty': 10,
      'totalValue': 80000,
      'firstItem': {
        'productId': 'PRD-001',
        'productNameSnapshot': 'Es Cincau Original',
        'unitSnapshot': 'pcs',
        'qtyPlaced': 10,
        'unitPriceSnapshot': 8000,
        'hasPhoto': false,
      },
    },
  ];
  final List<Map<String, dynamic>> sales = [
    {
      'id': 'CEK-DEMO-001',
      'documentNo': 'CEK-DEMO-001',
      'storeName': 'Toko Berkah',
      'storeId': 'TOK-001',
      'inspectionDate': DateTime.now().toIso8601String(),
      'itemCount': 1,
      'productId': 'PRD-001',
      'productName': 'Es Cincau Original',
      'unit': 'pcs',
      'soldQty': 65,
      'unitPrice': 8000,
      'totalBill': 520000,
    },
    {
      'id': 'CEK-DEMO-002',
      'documentNo': 'CEK-DEMO-002',
      'storeName': 'Toko Maju Jaya',
      'storeId': 'TOK-002',
      'inspectionDate': DateTime.now().toIso8601String(),
      'itemCount': 1,
      'productId': 'PRD-002',
      'productName': 'Kue Kering Cokelat',
      'unit': 'pcs',
      'soldQty': 160,
      'unitPrice': 12000,
      'totalBill': 1920000,
    },
    {
      'id': 'CEK-DEMO-003',
      'documentNo': 'CEK-DEMO-003',
      'storeName': 'Toko Sejahtera',
      'storeId': 'TOK-003',
      'inspectionDate': DateTime.now().toIso8601String(),
      'itemCount': 1,
      'productId': 'PRD-003',
      'productName': 'Jus Jeruk Botol',
      'unit': 'botol',
      'soldQty': 20,
      'unitPrice': 6000,
      'totalBill': 120000,
    },
  ];
  final List<Map<String, dynamic>> stores = [
    {'_id': 'TOK-001', 'name': 'Toko Berkah', 'status': 'active'},
    {'_id': 'TOK-002', 'name': 'Toko Maju Jaya', 'status': 'active'},
    {'_id': 'TOK-003', 'name': 'Toko Sejahtera', 'status': 'active'},
  ];

  String get _today => DateTime.now().toIso8601String().substring(0, 10);
  int get _consignedBalance =>
      consignments.fold<int>(0, (sum, row) => sum + row['totalQty'] as int) -
      sales
          .where((row) => row['consignmentId'] != null)
          .fold<int>(0, (sum, row) => sum + row['removedQty'] as int);

  int _balance(Map<String, dynamic> row) =>
      (row['totalQty'] as int) -
      sales
          .where((sale) => sale['consignmentId'] == row['_id'])
          .fold<int>(0, (sum, sale) => sum + sale['removedQty'] as int);

  Map<String, dynamic> _batch(Map<String, dynamic> row) {
    final item = row['firstItem'] as Map<String, dynamic>;
    final id = row['_id'] as String;
    return {
      'id': 'BATCH-${id.substring(4)}',
      'storeId': row['storeId'],
      'storeName': row['storeNameSnapshot'],
      'productId': item['productId'],
      'name': item['productNameSnapshot'],
      'unit': item['unitSnapshot'],
      'consignmentId': id,
      'available': _balance(row),
      'unitPrice': item['unitPriceSnapshot'],
      'version': 1 + sales.where((sale) => sale['consignmentId'] == id).length,
      'expiryDate':
          item['expiryDate'] ??
          DateTime.now().add(const Duration(days: 7)).toIso8601String(),
      'hasPhoto': item['hasPhoto'] == true,
    };
  }

  @override
  Future<Object?> request(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? query,
    bool authenticated = true,
    String? idempotencyKey,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    if (path == '/setup-guide') {
      return {
        'seen': true,
        'steps': {
          'workspace': true,
          'product': true,
          'store': true,
          'consignment': true,
        },
      };
    }
    if (path == '/subscriptions/authorize' && method == 'POST') {
      return {'allowed': true};
    }
    if (path == '/workspaces/current' && method == 'GET') {
      return {'workspace': workspace};
    }
    if (path == '/workspaces/current' && method == 'PATCH' && data is Map) {
      workspace.addAll(Map<String, dynamic>.from(data));
      return {'workspace': workspace};
    }
    if (path == '/workspaces/current/receipt' &&
        method == 'PATCH' &&
        data is Map) {
      workspace['receiptProfile'] = Map<String, dynamic>.from(data);
      return {'workspace': workspace};
    }
    if (path == '/reports/dashboard') {
      final month = query?['month']?.toString() ?? _today.substring(0, 7);
      final thisMonth = sales
          .where((row) => (row['inspectionDate'] as String).startsWith(month))
          .toList();
      final monthSales = thisMonth.fold<int>(
        0,
        (sum, row) => sum + row['totalBill'] as int,
      );
      final monthUnits = thisMonth.fold<int>(
        0,
        (sum, row) => sum + row['soldQty'] as int,
      );
      final previous = month == _today.substring(0, 7) ? 1900000 : 0;
      return {
        'month': month,
        'businessName': workspace['businessName'],
        'workspaceReady': true,
        'totalSales': monthSales,
        'soldUnits': monthUnits,
        'receivedAmount': monthSales,
        'previousSales': previous,
        'growthPercent': previous == 0
            ? null
            : ((monthSales / previous) - 1) * 100,
        'outstanding': 0,
        'consignedQty': _consignedBalance,
        'expiringBatchCount': 1,
        'salesTrend': List.generate(
          30,
          (index) => {
            'day': DateTime(
              int.parse(month.substring(0, 4)),
              int.parse(month.substring(5, 7)),
              index + 1,
            ).toIso8601String(),
            'amount': thisMonth
                .where(
                  (sale) =>
                      DateTime.parse(sale['inspectionDate'] as String).day ==
                      index + 1,
                )
                .fold<int>(0, (sum, sale) => sum + sale['totalBill'] as int),
          },
        ),
        'activities': <Object>[],
      };
    }
    if (path == '/products' && method == 'GET') {
      final search = query?['search']?.toString().toLowerCase() ?? '';
      final matching = products
          .where(
            (item) => (item['name'] as String).toLowerCase().contains(search),
          )
          .toList();
      return {
        'workspaceReady': true,
        'items': matching,
        'total': matching.length,
        'page': 1,
      };
    }
    if (path == '/products' && method == 'POST' && data is Map) {
      final input = Map<String, dynamic>.from(data);
      final production = DateTime.tryParse('${input['productionDate']}');
      final expiry = DateTime.tryParse('${input['expiryDate']}');
      final shelfLife = production == null || expiry == null
          ? 7
          : expiry.difference(production).inDays;
      final product = <String, dynamic>{
        '_id': 'PRD-${(products.length + 1).toString().padLeft(3, '0')}',
        'name': input['name'],
        'sku': input['sku'],
        'unit': input['unit'],
        'defaultShelfLifeDays': shelfLife,
        'productionDate': input['productionDate'],
        'expiryDate': input['expiryDate'],
        'ownerAvailableQty': input['initialStock'],
        'baseReferencePrice': input['baseReferencePrice'],
        'status': 'active',
      };
      products.add(product);
      return product;
    }
    if (path.endsWith('/photo') && method == 'POST' && data is FormData) {
      final bytes = <int>[];
      await for (final chunk in data.files.first.value.finalize()) {
        bytes.addAll(chunk);
      }
      _photos[path] = bytes;
      final parts = path.split('/');
      final collection = parts[1] == 'products' ? products : stores;
      final item = collection.firstWhere((row) => row['_id'] == parts[2]);
      item['imageUrl'] = 'demo-photo-${DateTime.now().microsecondsSinceEpoch}';
      return item;
    }
    if (path.endsWith('/photo') && method == 'DELETE') {
      _photos.remove(path);
      final id = path.split('/')[2];
      final item = stores.firstWhere((row) => row['_id'] == id);
      item.remove('imageUrl');
      return item;
    }
    if (path == '/stores' && method == 'GET') {
      final search = query?['search']?.toString().toLowerCase() ?? '';
      final items = stores
          .where(
            (item) => (item['name'] as String).toLowerCase().contains(search),
          )
          .toList();
      return {'items': items};
    }
    if (path == '/stores' && method == 'POST' && data is Map) {
      final store = <String, dynamic>{
        ...data,
        '_id': 'TOK-${(stores.length + 1).toString().padLeft(3, '0')}',
        'status': 'active',
      };
      stores.add(store);
      return store;
    }
    if (path.startsWith('/stores/') && !path.endsWith('/photo')) {
      final store = stores.firstWhere(
        (row) => row['_id'] == path.split('/')[2],
      );
      if (method == 'GET') return store;
      if (method == 'PATCH' && data is Map) {
        store.addAll(Map<String, dynamic>.from(data));
        return store;
      }
      if (method == 'POST' && path.endsWith('/archive')) {
        store['status'] = 'archived';
        return store;
      }
    }
    if (path.startsWith('/products/') && method == 'PATCH' && data is Map) {
      final id = path.split('/')[2];
      final product = products.firstWhere((item) => item['_id'] == id);
      product.addAll(Map<String, dynamic>.from(data));
      return product;
    }
    if (path == '/consignments/options') {
      return {
        'stores': stores,
        'products': products
            .map((item) => {...item, 'hasPhoto': item['imageUrl'] != null})
            .toList(),
      };
    }
    if (path == '/consignments' && method == 'GET') {
      final status = query?['status']?.toString() ?? 'all';
      final filtered = consignments
          .where((item) => status == 'all' || item['status'] == status)
          .toList();
      final qty = filtered.fold<int>(
        0,
        (sum, item) => sum + item['totalQty'] as int,
      );
      final value = filtered.fold<int>(
        0,
        (sum, item) => sum + item['totalValue'] as int,
      );
      return {
        'workspaceReady': true,
        'items': filtered.reversed.toList(),
        'total': filtered.length,
        'page': 1,
        'limit': 50,
        'summary': {
          'totalConsignments': filtered.length,
          'totalQty': qty,
          'totalValue': value,
        },
      };
    }
    if (path == '/consignments' && method == 'POST' && data is Map) {
      final input = Map<String, dynamic>.from(data);
      final store = stores.firstWhere(
        (item) => item['_id'] == input['storeId'],
      );
      final items = (input['items'] as List).cast<Map>();
      final qty = items.fold<int>(0, (sum, item) => sum + (item['qty'] as int));
      final value = items.fold<int>(
        0,
        (sum, item) => sum + (item['qty'] as int) * (item['unitPrice'] as int),
      );
      final first = items.first;
      final product = products.firstWhere(
        (item) => item['_id'] == first['productId'],
      );
      final row = <String, dynamic>{
        '_id':
            'PTP-DEMO-${(consignments.length + 1).toString().padLeft(3, '0')}',
        'documentNo':
            'PTP-DEMO-${(consignments.length + 1).toString().padLeft(3, '0')}',
        'storeId': store['_id'],
        'storeNameSnapshot': store['name'],
        'consignmentDate': input['consignmentDate'] ?? _today,
        'status': input['mode'] == 'confirmed' ? 'confirmed' : 'draft',
        'itemCount': items.length,
        'totalQty': qty,
        'totalValue': value,
        'firstItem': {
          'productId': product['_id'],
          'productNameSnapshot': product['name'],
          'unitSnapshot': product['unit'],
          'qtyPlaced': first['qty'],
          'unitPriceSnapshot': first['unitPrice'],
          'expiryDate': product['expiryDate'],
          'productionDate': product['productionDate'],
          'hasPhoto': product['imageUrl'] != null,
        },
      };
      consignments.add(row);
      if (row['status'] == 'confirmed') {
        for (final item in items) {
          final p = products.firstWhere(
            (entry) => entry['_id'] == item['productId'],
          );
          p['ownerAvailableQty'] =
              (p['ownerAvailableQty'] as int) - (item['qty'] as int);
        }
      }
      return {'_id': row['_id']};
    }
    if (path.startsWith('/consignments/') && method == 'GET') {
      final id = path.split('/')[2];
      final row = consignments.firstWhere((item) => item['_id'] == id);
      final first = row['firstItem'] as Map;
      final detail = {
        ...row,
        'items': [
          {
            'productId': first['productId'],
            'productNameSnapshot': first['productNameSnapshot'],
            'unitSnapshot': first['unitSnapshot'],
            'qtyPlaced': first['qtyPlaced'],
            'unitPriceSnapshot': first['unitPriceSnapshot'],
            'expiryDate':
                first['expiryDate'] ??
                DateTime.now().add(const Duration(days: 7)).toIso8601String(),
            'productionDate': first['productionDate'],
            'shelfLifeDaysSnapshot': 7,
          },
        ],
      };
      if (path.endsWith('/receipt')) {
        return {'businessName': workspace['businessName'], ...detail};
      }
      return detail;
    }
    if (path == '/reports/options' && method == 'GET') {
      return {'stores': stores, 'products': products};
    }
    if (path.startsWith('/reports/analytics/') && method == 'GET') {
      final kind = path.split('/').last;
      final month = query?['month']?.toString() ?? _today.substring(0, 7);
      final selectedConsignments = consignments
          .where(
            (row) =>
                (row['consignmentDate'] as String).startsWith(month) &&
                (query?['storeId'] == null ||
                    row['storeId'] == query?['storeId']) &&
                (query?['productId'] == null ||
                    (row['firstItem'] as Map)['productId'] ==
                        query?['productId']),
          )
          .toList();
      final selectedSales = sales.where((row) {
        final date = row['inspectionDate'] as String;
        return date.startsWith(month) &&
            (query?['storeId'] == null ||
                row['storeId'] == query?['storeId']) &&
            (query?['productId'] == null ||
                row['productId'] == query?['productId']);
      }).toList();
      final salesQty = selectedSales.fold<int>(
        0,
        (sum, row) => sum + row['soldQty'] as int,
      );
      final salesValue = selectedSales.fold<int>(
        0,
        (sum, row) => sum + row['totalBill'] as int,
      );
      final groupedSales = <String, Map<String, dynamic>>{};
      for (final sale in selectedSales) {
        final byProduct = kind == 'sales-products';
        final key = (byProduct ? sale['productId'] : sale['storeId']) as String;
        final group = groupedSales.putIfAbsent(
          key,
          () => {
            'id': key,
            'name': byProduct ? sale['productName'] : sale['storeName'],
            'quantity': 0,
            'amount': 0,
            'unit': sale['unit'],
          },
        );
        group['quantity'] =
            (group['quantity'] as int) + (sale['soldQty'] as int);
        group['amount'] = (group['amount'] as int) + (sale['totalBill'] as int);
      }
      final salesRows = groupedSales.values.toList();
      if (kind == 'low-stores' || kind == 'top-stores') {
        salesRows.sort(
          (a, b) => kind == 'top-stores'
              ? (b['quantity'] as int).compareTo(a['quantity'] as int)
              : (a['quantity'] as int).compareTo(b['quantity'] as int),
        );
      }
      final rows = switch (kind) {
        'sales-stores' ||
        'sales-products' ||
        'low-stores' ||
        'top-stores' => salesRows,
        'undelivered' =>
          stores
              .where(
                (store) => !selectedConsignments.any(
                  (row) => row['storeId'] == store['_id'],
                ),
              )
              .map(
                (store) => <String, dynamic>{
                  'id': store['_id'],
                  'name': store['name'],
                  'quantity': 0,
                  'amount': 0,
                },
              )
              .toList(),
        'consignments' =>
          selectedConsignments
              .map(
                (row) => <String, dynamic>{
                  'id': row['_id'],
                  'name': row['status'],
                  'quantity': row['totalQty'],
                  'amount': row['totalValue'],
                },
              )
              .toList(),
        _ => <Map<String, dynamic>>[],
      };
      return {
        'kind': kind,
        'month': month,
        'workspaceReady': true,
        'businessName': workspace['businessName'],
        'summary': {
          'documents': kind == 'consignments'
              ? selectedConsignments.length
              : selectedSales.length,
          'units': kind == 'consignments'
              ? selectedConsignments.fold<int>(
                  0,
                  (sum, row) => sum + row['totalQty'] as int,
                )
              : salesQty,
          'amount': kind == 'consignments'
              ? selectedConsignments.fold<int>(
                  0,
                  (sum, row) => sum + row['totalValue'] as int,
                )
              : salesValue,
          'products': products.length,
          'stores': stores.length,
          'destroyed': 0,
          'destroyedValue': 0,
          'paid': salesValue,
          'outstanding': 0,
          'statusCounts': {'confirmed': selectedConsignments.length},
        },
        'rows': rows,
      };
    }
    if (path.startsWith('/inspections/') && method == 'GET') {
      if (path.endsWith('/receipt')) {
        final id = path.split('/')[2];
        final entry = sales.firstWhere((item) => item['id'] == id);
        return {
          'businessName': workspace['businessName'],
          'documentNo': entry['documentNo'],
          'storeName': entry['storeName'],
          'inspectionDate': entry['inspectionDate'],
          'totalBill': entry['totalBill'],
          'items': [
            {
              'productName': entry['productName'],
              'unit': entry['unit'],
              'qtyBefore': entry['soldQty'],
              'sold': entry['soldQty'],
              'remainAtStore': 0,
              'returned': 0,
              'destroyed': 0,
              'variance': 0,
              'unitPrice': entry['unitPrice'],
            },
          ],
        };
      }
      final section = path.split('/').last;
      final batches = consignments
          .where((row) => row['status'] == 'confirmed' && _balance(row) > 0)
          .map(_batch)
          .toList();
      if (path.contains('/batches/')) {
        return {
          ...batches.firstWhere((row) => row['id'] == section),
          'today': _today,
        };
      }
      final selectedBatches = batches
          .where(
            (row) =>
                query?['storeId'] == null ||
                row['storeId'] == query?['storeId'],
          )
          .toList();
      final items = switch (section) {
        'stores' =>
          stores
              .where(
                (store) =>
                    batches.any((batch) => batch['storeId'] == store['_id']),
              )
              .map((store) {
                final active = batches.where(
                  (batch) => batch['storeId'] == store['_id'],
                );
                return <String, dynamic>{
                  'id': store['_id'],
                  'name': store['name'],
                  'batches': active.length,
                  'quantity': active.fold<int>(
                    0,
                    (sum, batch) => sum + batch['available'] as int,
                  ),
                  'photoProductId': null,
                  'hasPhoto': false,
                };
              })
              .toList(),
        'batches' => selectedBatches,
        'completed' =>
          sales
              .where(
                (sale) =>
                    query?['search'] == null ||
                    (sale['storeName'] as String).toLowerCase().contains(
                      query!['search'].toString().toLowerCase(),
                    ),
              )
              .toList(),
        _ => <Map<String, dynamic>>[],
      };
      return {
        'items': items,
        'total': items.length,
        'page': 1,
        'workspaceReady': true,
        'today': _today,
      };
    }
    if (path == '/inspections' && method == 'POST' && data is Map) {
      final items = (data['items'] as List).cast<Map>();
      final batchId = items.first['batchId'];
      final row = consignments.firstWhere(
        (entry) => _batch(entry)['id'] == batchId,
      );
      final item = row['firstItem'] as Map<String, dynamic>;
      final sold = items.fold<int>(
        0,
        (sum, item) => sum + (item['sold'] as int),
      );
      final removed = items.fold<int>(
        0,
        (sum, item) =>
            sum +
            (item['sold'] as int) +
            (item['returned'] as int) +
            (item['destroyed'] as int),
      );
      final id = 'CEK-DEMO-${(sales.length + 1).toString().padLeft(3, '0')}';
      sales.add({
        'id': id,
        'documentNo': id,
        'storeName': row['storeNameSnapshot'],
        'storeId': row['storeId'],
        'inspectionDate': DateTime.now().toIso8601String(),
        'itemCount': items.length,
        'consignmentId': row['_id'],
        'productId': item['productId'],
        'productName': item['productNameSnapshot'],
        'unit': item['unitSnapshot'],
        'soldQty': sold,
        'removedQty': removed,
        'unitPrice': item['unitPriceSnapshot'],
        'totalBill': sold * (item['unitPriceSnapshot'] as int),
      });
      return {'id': id};
    }
    throw UnsupportedError('Aksi demo belum tersedia: $method $path');
  }

  @override
  Future<List<int>> getBytes(String path) async =>
      _photos[path] ??
      (throw UnsupportedError('Foto contoh belum tersedia di demo.'));
}

class _DemoTokenStore implements TokenStore {
  @override
  int get generation => 0;
  @override
  bool get persistsSession => false;
  @override
  Future<SessionTokens?> readTokens() async => null;
  @override
  Future<String?> readAccessToken() async => null;
  @override
  Future<void> save(SessionTokens tokens, {bool persist = true}) async {}
  @override
  Future<void> renew(
    SessionTokens tokens, {
    required int expectedGeneration,
    required String expectedRefreshToken,
  }) async {}
  @override
  Future<void> clear() async {}
}
