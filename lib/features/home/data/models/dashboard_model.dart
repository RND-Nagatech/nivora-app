import '../../domain/entities/dashboard.dart';

class DashboardModel {
  static Dashboard parse(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Format ringkasan tidak sesuai.');
    }
    int integer(String key) {
      final field = value[key];
      if (field is! num) throw FormatException('Ringkasan $key tidak valid.');
      return field.round();
    }

    final trend = value['salesTrend'];
    final activity = value['activities'];
    if (trend is! List ||
        activity is! List ||
        value['month'] is! String ||
        value['workspaceReady'] is! bool ||
        value['soldUnits'] is! num ||
        value['consignedQty'] is! num) {
      throw const FormatException('Isi ringkasan tidak sesuai.');
    }
    return Dashboard(
      month: value['month'] as String,
      businessName: value['businessName'] as String?,
      workspaceReady: value['workspaceReady'] as bool,
      totalSales: integer('totalSales'),
      soldUnits: value['soldUnits'] as num,
      receivedAmount: integer('receivedAmount'),
      previousSales: integer('previousSales'),
      growthPercent: (value['growthPercent'] as num?)?.round(),
      outstanding: integer('outstanding'),
      consignedQty: value['consignedQty'] as num,
      expiringBatchCount: integer('expiringBatchCount'),
      salesTrend: trend.map((row) {
        if (row is! Map<String, dynamic>) {
          throw const FormatException('Grafik tidak valid.');
        }
        return SaleDay(
          DateTime.parse(row['day'] as String),
          (row['amount'] as num).round(),
        );
      }).toList(),
      activities: activity.map((row) {
        if (row is! Map<String, dynamic>) {
          throw const FormatException('Aktivitas tidak valid.');
        }
        return DashboardActivity(
          type: row['type'] as String,
          title: row['title'] as String,
          occurredAt: DateTime.parse(row['occurredAt'] as String),
          amount: (row['amount'] as num?)?.round(),
        );
      }).toList(),
    );
  }
}
