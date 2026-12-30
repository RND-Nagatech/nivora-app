import 'report.dart';

abstract final class ReportFormat {
  static const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  static String month(String value) {
    final parts = value.split('-');
    final index = int.tryParse(parts.last) ?? 1;
    return index >= 1 && index <= 12
        ? '${months[index - 1].substring(0, 3)} ${parts.first}'
        : value;
  }

  static String monthLong(String value) {
    final parts = value.split('-');
    final index = int.tryParse(parts.last) ?? 1;
    return index >= 1 && index <= 12
        ? '${months[index - 1]} ${parts.first}'
        : value;
  }

  static String number(num n) {
    final parts = n.toStringAsFixed(n == n.roundToDouble() ? 0 : 2).split('.');
    final whole = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return parts.length == 1
        ? whole
        : '$whole,${parts.last.replaceFirst(RegExp(r'0+$'), '')}';
  }

  static String money(num n) => 'Rp${number(n)}';
  static bool isMoney(String label, ReportKind kind) {
    final key = label.toLowerCase();
    return key.contains('nilai') ||
        key.contains('penjualan') ||
        key.contains('tagihan') ||
        key == 'dibayar' ||
        (kind == ReportKind.receivables && key == 'sisa');
  }

  static String date(String? value) {
    final d = value == null ? null : DateTime.tryParse(value)?.toLocal();
    return d == null
        ? '-'
        : '${d.day} ${months[d.month - 1].substring(0, 3)} ${d.year}';
  }

  static String status(String value) => switch (value) {
    'confirmed' => 'Dikonfirmasi',
    'draft' => 'Draft',
    'voided' => 'Dibatalkan',
    _ => value,
  };
  static String reason(String? value) => switch (value?.toLowerCase()) {
    'expired' => 'Kedaluwarsa',
    'spoiled' => 'Basi',
    'leaking' => 'Bocor',
    'damaged' => 'Kemasan rusak',
    'quality_decline' => 'Kualitas menurun',
    'other' => 'Lainnya',
    null || '' => '-',
    _ => value!,
  };
}

class ReportTable {
  final List<String> headings;
  final List<List<Object>> rows;
  final List<(String, Object)> summary;
  const ReportTable(this.headings, this.rows, this.summary);

  factory ReportTable.fromReport(Report r) {
    switch (r.kind) {
      case ReportKind.salesStores:
      case ReportKind.lowStores:
      case ReportKind.topStores:
        return ReportTable(
          ['Toko', 'Terjual', 'Nilai penjualan'],
          [
            for (final x in r.rows) [x.name, x.quantity, x.amount],
          ],
          [('Total terjual', r.units), ('Total penjualan', r.amount)],
        );
      case ReportKind.salesProducts:
        return ReportTable(
          [
            'Produk',
            'Terjual',
            'Nilai penjualan',
            'Sisa',
            'Dibawa pulang',
            'Dimusnahkan',
          ],
          [
            for (final x in r.rows)
              [
                x.name,
                x.quantity,
                x.amount,
                x.remaining,
                x.returned,
                x.destroyed,
              ],
          ],
          [
            ('Total produk', r.products),
            ('Total terjual', r.units),
            ('Total penjualan', r.amount),
          ],
        );
      case ReportKind.destroyed:
        return ReportTable(
          ['Produk', 'Jumlah', 'Alasan', 'Estimasi nilai'],
          [
            for (final x in r.rows)
              [x.name, x.quantity, ReportFormat.reason(x.reason), x.amount],
          ],
          [
            ('Total dimusnahkan', r.destroyed),
            ('Estimasi nilai', r.destroyedValue),
          ],
        );
      case ReportKind.consignments:
        return ReportTable(
          ['Status', 'Jumlah unit', 'Nilai Barang'],
          [
            for (final x in r.rows)
              [ReportFormat.status(x.name), x.quantity, x.amount],
          ],
          [
            ('Total penitipan', r.documents),
            ('Total unit dikonfirmasi', r.units),
            ('Nilai Barang', r.amount),
            for (final s in ['confirmed', 'draft', 'voided'])
              (ReportFormat.status(s), r.statusCounts[s] ?? 0),
          ],
        );
      case ReportKind.undelivered:
        return ReportTable(
          ['Toko', 'Terakhir penitipan'],
          [
            for (final x in r.rows) [x.name, ReportFormat.date(x.lastDate)],
          ],
          [('Total toko', r.stores)],
        );
      case ReportKind.receivables:
        return ReportTable(
          ['Toko', 'Tagihan', 'Dibayar', 'Sisa'],
          [
            for (final x in r.rows) [x.name, x.amount, x.paid, x.outstanding],
          ],
          [
            ('Total tagihan', r.amount),
            ('Dibayar', r.paid),
            ('Sisa tagihan', r.outstanding),
          ],
        );
    }
  }
}
