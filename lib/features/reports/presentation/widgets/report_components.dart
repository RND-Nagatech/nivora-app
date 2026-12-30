import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../utils/app_assets.dart';
import '../../../../utils/color.dart';
import '../../domain/entities/report.dart';
import '../../domain/entities/report_table.dart';

const reportGreen = Color(0xFF078B29);
const reportPale = Color(0xFFE8F7E9);
const reportBorder = Color(0xFFE3E8E3);
const reportPalette = [
  Color(0xFF078B29),
  Color(0xFF31B546),
  Color(0xFF70CF70),
  Color(0xFFA9E6A2),
  Color(0xFFB9C5BC),
];

IconData reportIcon(ReportKind kind) => switch (kind) {
  ReportKind.salesStores => Icons.bar_chart_rounded,
  ReportKind.salesProducts => Icons.view_in_ar_outlined,
  ReportKind.destroyed => Icons.delete_outline_rounded,
  ReportKind.consignments => Icons.assignment_outlined,
  ReportKind.undelivered => Icons.local_shipping_outlined,
  ReportKind.lowStores => Icons.trending_down_rounded,
  ReportKind.topStores => Icons.trending_up_rounded,
  ReportKind.receivables => Icons.account_balance_wallet_outlined,
};

BoxDecoration reportCard({double radius = 15}) => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: reportBorder),
  boxShadow: const [
    BoxShadow(color: Color(0x0B193B21), blurRadius: 10, offset: Offset(0, 3)),
  ],
);

class ReportPeriodField extends StatelessWidget {
  final String month;
  final VoidCallback onTap;
  const ReportPeriodField({
    super.key,
    required this.month,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Text(
        'Periode',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: reportCard(radius: 12),
            child: Row(
              children: [
                const Icon(Icons.calendar_month_outlined, size: 21),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    ReportFormat.monthLong(month),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down_rounded, size: 21),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

class ReportMetric extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final bool compact;
  const ReportMetric(
    this.label,
    this.value,
    this.icon, {
    super.key,
    this.compact = false,
  });
  @override
  Widget build(BuildContext context) => Container(
    decoration: reportCard(radius: 13),
    padding: const EdgeInsets.all(10),
    child: compact
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: reportGreen, size: 21),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(fontSize: 10, color: AppColors.muted),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          )
        : Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: reportPale,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: reportGreen, size: 23),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
  );
}

class StoreBars extends StatelessWidget {
  final List<ReportRow> rows;
  const StoreBars(this.rows, {super.key});
  @override
  Widget build(BuildContext context) {
    final top = rows.where((r) => r.quantity > 0).take(5).toList();
    if (top.isEmpty) return const SizedBox.shrink();
    final max = top.map((r) => r.quantity).reduce(math.max);
    return Container(
      decoration: reportCard(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Penjualan per Toko',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < top.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                children: [
                  SizedBox(
                    width: 88,
                    child: Text(
                      top[i].name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (_, box) => Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width:
                              box.maxWidth * (top[i].quantity / max).toDouble(),
                          height: 13,
                          decoration: BoxDecoration(
                            color: reportPalette[i],
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${ReportFormat.number(top[i].quantity)} unit',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class ProductDonut extends StatelessWidget {
  final List<ReportRow> rows;
  const ProductDonut(this.rows, {super.key});
  @override
  Widget build(BuildContext context) {
    final sorted = rows.where((r) => r.quantity > 0).toList()
      ..sort((a, b) => b.quantity.compareTo(a.quantity));
    if (sorted.isEmpty) return const SizedBox.shrink();
    final total = sorted.fold<num>(0, (a, b) => a + b.quantity);
    final values = [for (final r in sorted.take(4)) r.quantity.toDouble()];
    final names = [for (final r in sorted.take(4)) r.name];
    if (sorted.length > 4) {
      values.add(
        sorted.skip(4).fold<double>(0, (a, b) => a + b.quantity.toDouble()),
      );
      names.add('Lainnya');
    }
    return Container(
      decoration: reportCard(),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          SizedBox(
            width: 116,
            height: 116,
            child: CustomPaint(
              painter: _DonutPainter(values),
              child: const Center(
                child: Text(
                  'Komposisi\nPenjualan',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              children: [
                for (var i = 0; i < values.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: reportPalette[i],
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            names[i],
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                        Text(
                          '${(values[i] / total * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> values;
  const _DonutPainter(this.values);
  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return;
    final rect = (Offset.zero & size).deflate(10);
    var angle = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2;
      canvas.drawArc(
        rect,
        angle,
        sweep,
        false,
        Paint()
          ..color = reportPalette[i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 20,
      );
      angle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.values != values;
}

class ReportNotice extends StatelessWidget {
  final IconData icon;
  final String text;
  const ReportNotice(this.icon, this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: reportPale,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Icon(icon, color: reportGreen),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
      ],
    ),
  );
}

class ReportRows extends StatelessWidget {
  final Report report;
  const ReportRows(this.report, {super.key});

  @override
  Widget build(BuildContext context) {
    if (report.rows.isEmpty) {
      return Container(
        decoration: reportCard(),
        padding: const EdgeInsets.all(24),
        child: const Center(
          child: Column(
            children: [
              AppEmptyIllustration(
                asset: AppAssets.emptyGeneral,
                semanticLabel: 'Ilustrasi laporan tanpa data',
              ),
              SizedBox(height: 12),
              Text(
                'Belum ada data pada periode ini',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
    }
    final kind = report.kind;
    final headings = switch (kind) {
      ReportKind.salesProducts => ['Produk', 'Terjual', 'Nilai Penjualan'],
      ReportKind.destroyed => ['Produk', 'Jumlah', 'Alasan'],
      ReportKind.undelivered => ['Toko', 'Terakhir Penitipan'],
      ReportKind.receivables => ['Toko', 'Dibayar', 'Sisa'],
      ReportKind.consignments => ['Status', 'Unit', 'Nilai Barang'],
      _ => ['Toko', 'Terjual', 'Nilai Penjualan'],
    };
    Widget line(
      List<String> cells, {
      bool heading = false,
      IconData? icon,
      Color? iconColor,
    }) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, color: iconColor ?? reportGreen, size: 19),
            const SizedBox(width: 6),
          ],
          for (var i = 0; i < cells.length; i++)
            Expanded(
              flex: i == 0 ? 5 : 3,
              child: Padding(
                padding: const EdgeInsets.only(right: 3),
                child: Text(
                  cells[i],
                  textAlign: i == 0 ? TextAlign.start : TextAlign.end,
                  style: TextStyle(
                    fontSize: heading ? 11 : 12,
                    fontWeight: heading || i == 0
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: heading ? AppColors.muted : AppColors.ink,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    List<String> cells(ReportRow row) => switch (kind) {
      ReportKind.salesProducts => [
        row.name,
        '${ReportFormat.number(row.quantity)} unit',
        ReportFormat.money(row.amount),
      ],
      ReportKind.destroyed => [
        row.name,
        '${ReportFormat.number(row.quantity)} unit',
        ReportFormat.reason(row.reason),
      ],
      ReportKind.undelivered => [row.name, ReportFormat.date(row.lastDate)],
      ReportKind.receivables => [
        row.name,
        ReportFormat.money(row.paid),
        ReportFormat.money(row.outstanding),
      ],
      ReportKind.consignments => [
        ReportFormat.status(row.name),
        ReportFormat.number(row.quantity),
        ReportFormat.money(row.amount),
      ],
      _ => [
        row.name,
        ReportFormat.number(row.quantity),
        ReportFormat.money(row.amount),
      ],
    };
    return Container(
      decoration: reportCard(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ColoredBox(
            color: const Color(0xFFF3F5F3),
            child: line(headings, heading: true),
          ),
          for (var i = 0; i < report.rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: reportBorder),
            if (kind == ReportKind.salesProducts ||
                kind == ReportKind.destroyed)
              Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: line(cells(report.rows[i])),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: Text(
                        kind == ReportKind.destroyed
                            ? 'Estimasi nilai ${ReportFormat.money(report.rows[i].amount)}'
                            : 'Sisa ${ReportFormat.number(report.rows[i].remaining)} · Dibawa pulang ${ReportFormat.number(report.rows[i].returned)} · Dimusnahkan ${ReportFormat.number(report.rows[i].destroyed)}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              line(
                cells(report.rows[i]),
                icon: kind == ReportKind.topStores && i < 3
                    ? Icons.emoji_events_rounded
                    : null,
                iconColor: [Colors.amber, Colors.blueGrey, Colors.brown][i % 3],
              ),
          ],
        ],
      ),
    );
  }
}
