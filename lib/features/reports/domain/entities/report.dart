enum ReportKind {
  salesStores('sales-stores', 'Penjualan per Toko'),
  salesProducts('sales-products', 'Penjualan per Produk'),
  destroyed('destroyed', 'Produk Dimusnahkan'),
  consignments('consignments', 'Rekap Penitipan'),
  undelivered('undelivered', 'Toko Belum Dikirim'),
  lowStores('low-stores', 'Toko Kurang Laku'),
  topStores('top-stores', 'Toko Paling Rame'),
  receivables('receivables', 'Piutang & Pembayaran');

  final String key;
  final String title;
  const ReportKind(this.key, this.title);
}

class ReportRow {
  final String id, name;
  final String? unit, reason, lastDate;
  final num quantity, amount, remaining, returned, destroyed, paid, outstanding;
  const ReportRow({
    required this.id,
    required this.name,
    required this.quantity,
    required this.amount,
    this.unit,
    this.reason,
    this.lastDate,
    this.remaining = 0,
    this.returned = 0,
    this.destroyed = 0,
    this.paid = 0,
    this.outstanding = 0,
  });
}

class Report {
  final ReportKind kind;
  final String month;
  final String? businessName, storeFilter, productFilter;
  final bool workspaceReady;
  final num documents,
      units,
      amount,
      products,
      stores,
      destroyed,
      destroyedValue,
      paid,
      outstanding;
  final Map<String, num> statusCounts;
  final List<ReportRow> rows;
  const Report({
    required this.kind,
    required this.month,
    required this.workspaceReady,
    this.businessName,
    this.storeFilter,
    this.productFilter,
    required this.documents,
    required this.units,
    required this.amount,
    required this.products,
    required this.stores,
    required this.destroyed,
    required this.destroyedValue,
    required this.paid,
    required this.outstanding,
    required this.statusCounts,
    required this.rows,
  });
}

class ReportOption {
  final String id, name;
  const ReportOption(this.id, this.name);
}

class ReportOptions {
  final List<ReportOption> stores, products;
  const ReportOptions(this.stores, this.products);
}
