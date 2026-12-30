class SaleDay {
  final DateTime day;
  final int amount;
  const SaleDay(this.day, this.amount);
}

class DashboardActivity {
  final String type;
  final String title;
  final DateTime occurredAt;
  final int? amount;
  const DashboardActivity({
    required this.type,
    required this.title,
    required this.occurredAt,
    this.amount,
  });
}

class Dashboard {
  final String month;
  final String? businessName;
  final bool workspaceReady;
  final int totalSales;
  final num soldUnits;
  final int receivedAmount;
  final int previousSales;
  final int? growthPercent;
  final int outstanding;
  final num consignedQty;
  final int expiringBatchCount;
  final List<SaleDay> salesTrend;
  final List<DashboardActivity> activities;
  const Dashboard({
    required this.month,
    required this.businessName,
    required this.workspaceReady,
    required this.totalSales,
    required this.soldUnits,
    this.receivedAmount = 0,
    required this.previousSales,
    required this.growthPercent,
    required this.outstanding,
    required this.consignedQty,
    required this.expiringBatchCount,
    required this.salesTrend,
    required this.activities,
  });
}
