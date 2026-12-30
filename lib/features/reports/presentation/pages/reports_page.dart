import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/widgets/app_system_ui.dart';
import '../../../../shared/widgets/app_scroll_aware_header.dart';
import '../../../../shared/widgets/app_month_picker.dart';
import '../../../../shared/widgets/app_search_dropdown.dart';
import '../../../../utils/color.dart';
import '../../domain/entities/report.dart';
import '../../domain/entities/report_table.dart';
import '../../domain/repositories/report_files.dart';
import '../bloc/reports_bloc.dart';
import '../bloc/reports_event.dart';
import '../bloc/reports_state.dart';
import '../widgets/report_components.dart';

Widget _reportHeader(String title, VoidCallback onBack, {Widget? action}) =>
    ColoredBox(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(
          children: [
            IconButton(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 21),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: appHeaderTitleStyle)),
            ?action,
          ],
        ),
      ),
    );

class ReportsPage extends StatefulWidget {
  final VoidCallback onBack;
  const ReportsPage({super.key, required this.onBack});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _month(BuildContext context, String selected) async {
    final bloc = context.read<ReportsBloc>();
    final month = await showAppMonthPicker(context, selected);
    if (month != null && !bloc.isClosed) bloc.add(ReportMonthChanged(month));
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: AppSystemUi.lightCanvas,
    child: Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            AppScrollAwareHeader(
              controller: _scrollController,
              child: _reportHeader('Laporan', widget.onBack),
            ),
            Expanded(
              child: BlocBuilder<ReportsBloc, ReportsState>(
                builder: (context, state) => ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  children: [
                    ReportPeriodField(
                      month: state.month,
                      onTap: () => _month(context, state.month),
                    ),
                    const SizedBox(height: 14),
                    _reportMenuGroup(
                      context,
                      state.month,
                      'Penjualan & Produk',
                      const [
                        ReportKind.salesStores,
                        ReportKind.salesProducts,
                        ReportKind.destroyed,
                        ReportKind.consignments,
                      ],
                    ),
                    const SizedBox(height: 16),
                    _reportMenuGroup(
                      context,
                      state.month,
                      'Performa Toko',
                      const [
                        ReportKind.undelivered,
                        ReportKind.lowStores,
                        ReportKind.topStores,
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _reportMenuGroup(
  BuildContext context,
  String month,
  String title,
  List<ReportKind> kinds,
) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(
      title,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
    ),
    const SizedBox(height: 8),
    Container(
      decoration: reportCard(radius: 14),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final kind in kinds) ...[
            Material(
              color: Colors.white,
              child: InkWell(
                onTap: () => context.push('/reports/${kind.key}?month=$month'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: _reportMenuAccent(kind).withValues(alpha: .11),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          reportIcon(kind),
                          color: _reportMenuAccent(kind),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              kind == ReportKind.receivables
                                  ? 'Piutang dan Pembayaran per Toko'
                                  : kind.title,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _reportMenuSubtitle(kind),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, size: 21),
                    ],
                  ),
                ),
              ),
            ),
            if (kind != kinds.last)
              const Divider(height: 1, thickness: 1, color: reportBorder),
          ],
        ],
      ),
    ),
  ],
);

Color _reportMenuAccent(ReportKind kind) => switch (kind) {
  ReportKind.salesStores || ReportKind.topStores => AppColors.menuGreen,
  ReportKind.salesProducts => AppColors.menuGold,
  ReportKind.consignments => AppColors.menuPurple,
  ReportKind.destroyed || ReportKind.lowStores => AppColors.menuRed,
  ReportKind.undelivered => AppColors.menuBlue,
  ReportKind.receivables => const Color(0xFF16864A),
};

String _reportMenuSubtitle(ReportKind kind) => switch (kind) {
  ReportKind.salesStores => 'Ringkasan penjualan tiap toko',
  ReportKind.salesProducts => 'Performa penjualan tiap produk',
  ReportKind.destroyed => 'Barang basi, rusak, atau kedaluwarsa',
  ReportKind.consignments => 'Seluruh aktivitas penitipan',
  ReportKind.undelivered => 'Toko yang belum menerima penitipan',
  ReportKind.lowStores => 'Toko dengan penjualan terendah',
  ReportKind.topStores => 'Toko dengan penjualan tertinggi',
  ReportKind.receivables => 'Tagihan, pembayaran, dan sisa piutang',
};

class ReportDetailPage extends StatefulWidget {
  final ReportKind kind;
  const ReportDetailPage({super.key, required this.kind});

  @override
  State<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends State<ReportDetailPage> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _month(BuildContext context, String selected) async {
    final bloc = context.read<ReportsBloc>();
    final month = await showAppMonthPicker(context, selected);
    if (month != null && !bloc.isClosed) bloc.add(ReportMonthChanged(month));
  }

  Future<void> _filters(BuildContext context, ReportsState state) async {
    final bloc = context.read<ReportsBloc>();
    bloc.add(const ReportOptionsRequested());
    final selected = await showModalBottomSheet<(String?, String?)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: _FilterSheet(
          storeId: state.storeId,
          productId: state.productId,
          allowProduct: widget.kind != ReportKind.receivables,
        ),
      ),
    );
    if (selected != null && !bloc.isClosed) {
      bloc.add(ReportFiltersChanged(selected.$1, selected.$2));
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: AppSystemUi.lightCanvas,
    child: BlocConsumer<ReportsBloc, ReportsState>(
      listenWhen: (a, b) => a.noticeId != b.noticeId,
      listener: (context, state) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(state.notice ?? ''))),
      builder: (context, state) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              AppScrollAwareHeader(
                controller: _scrollController,
                child: _reportHeader(
                  widget.kind.title,
                  () => context.pop(),
                  action: IconButton(
                    tooltip: 'Filter toko dan produk',
                    onPressed: () => _filters(context, state),
                    icon: Icon(
                      Icons.tune_rounded,
                      color: state.storeId != null || state.productId != null
                          ? reportGreen
                          : AppColors.ink,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  children: [
                    ReportPeriodField(
                      month: state.month,
                      onTap: () => _month(context, state.month),
                    ),
                    if (state.storeId != null || state.productId != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            children: [
                              if (state.storeId != null)
                                Text(
                                  'Toko: ${state.report?.storeFilter ?? state.storeId}',
                                ),
                              if (state.productId != null)
                                Text(
                                  'Produk: ${state.report?.productFilter ?? state.productId}',
                                ),
                              TextButton.icon(
                                onPressed: () =>
                                    context.read<ReportsBloc>().add(
                                      const ReportFiltersChanged(null, null),
                                    ),
                                icon: const Icon(Icons.close, size: 16),
                                label: const Text('Hapus filter'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    if (state.status == ReportStatus.loading ||
                        state.status == ReportStatus.initial)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (state.status == ReportStatus.failure)
                      Column(
                        children: [
                          Text(state.error ?? 'Laporan belum dapat dimuat.'),
                          TextButton(
                            onPressed: () => context.read<ReportsBloc>().add(
                              const ReportRetried(),
                            ),
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      )
                    else if (state.report case final report?) ...[
                      ..._content(report),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: state.report == null || state.exporting
                        ? null
                        : () => context.read<ReportsBloc>().add(
                            const ReportExportRequested(ReportFileFormat.pdf),
                          ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: reportGreen,
                      side: const BorderSide(color: reportGreen),
                      minimumSize: const Size(0, 42),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text('Export PDF'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: state.report == null || state.exporting
                        ? null
                        : () => context.read<ReportsBloc>().add(
                            const ReportExportRequested(ReportFileFormat.excel),
                          ),
                    style: FilledButton.styleFrom(
                      backgroundColor: reportGreen,
                      minimumSize: const Size(0, 42),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.table_view_outlined, size: 18),
                    label: const Text('Export Excel'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  List<Widget> _content(Report r) {
    final metrics = switch (widget.kind) {
      ReportKind.salesStores => [
        ReportMetric(
          'Total Terjual',
          '${ReportFormat.number(r.units)} unit',
          Icons.layers_outlined,
        ),
        ReportMetric(
          'Total Penjualan',
          ReportFormat.money(r.amount),
          Icons.sell_outlined,
        ),
      ],
      ReportKind.lowStores || ReportKind.topStores => <ReportMetric>[],
      ReportKind.salesProducts => [
        ReportMetric(
          'Total Produk',
          ReportFormat.number(r.products),
          Icons.view_in_ar_outlined,
        ),
        ReportMetric(
          'Total Terjual',
          '${ReportFormat.number(r.units)} unit',
          Icons.layers_outlined,
        ),
      ],
      ReportKind.destroyed => [
        ReportMetric(
          'Total Dimusnahkan',
          '${ReportFormat.number(r.destroyed)} unit',
          Icons.delete_outline,
        ),
        ReportMetric(
          'Estimasi Nilai',
          ReportFormat.money(r.destroyedValue),
          Icons.sell_outlined,
        ),
      ],
      ReportKind.consignments => [
        ReportMetric(
          'Total Penitipan',
          ReportFormat.number(r.documents),
          Icons.assignment_outlined,
          compact: true,
        ),
        ReportMetric(
          'Total Unit',
          ReportFormat.number(r.units),
          Icons.layers_outlined,
          compact: true,
        ),
        ReportMetric(
          'Nilai Barang',
          ReportFormat.money(r.amount),
          Icons.sell_outlined,
          compact: true,
        ),
      ],
      ReportKind.undelivered => [
        ReportMetric(
          'Total Toko',
          ReportFormat.number(r.stores),
          Icons.storefront_outlined,
        ),
      ],
      ReportKind.receivables => [
        ReportMetric(
          'Total Tagihan',
          ReportFormat.money(r.amount),
          Icons.receipt_long_outlined,
        ),
        ReportMetric(
          'Dibayar',
          ReportFormat.money(r.paid),
          Icons.payments_outlined,
        ),
      ],
    };
    return [
      if (metrics.isNotEmpty)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < metrics.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: metrics[i]),
            ],
          ],
        ),
      const SizedBox(height: 14),
      if (widget.kind == ReportKind.salesStores) StoreBars(r.rows),
      if (widget.kind == ReportKind.salesProducts) ProductDonut(r.rows),
      if (widget.kind == ReportKind.undelivered)
        const ReportNotice(
          Icons.local_shipping_outlined,
          'Toko aktif yang belum menerima penitipan pada periode ini.',
        ),
      if (widget.kind == ReportKind.lowStores)
        const ReportNotice(
          Icons.trending_down_rounded,
          'Toko dengan jumlah terjual terendah pada periode ini.',
        ),
      if (widget.kind == ReportKind.topStores)
        const ReportNotice(
          Icons.trending_up_rounded,
          'Toko dengan jumlah terjual tertinggi pada periode ini.',
        ),
      if (widget.kind == ReportKind.receivables)
        const ReportNotice(
          Icons.info_outline,
          'Tagihan dibuat pada periode ini. Pembayaran dan sisa menunjukkan posisi terakhir tagihan.',
        ),
      if (widget.kind == ReportKind.consignments) ...[
        Container(
          decoration: reportCard(),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Status Penitipan',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              for (final status in ['confirmed', 'draft', 'voided']) ...[
                if (status != 'confirmed')
                  const Divider(height: 1, color: reportBorder),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  child: Row(
                    children: [
                      Icon(
                        status == 'confirmed'
                            ? Icons.check_circle
                            : status == 'draft'
                            ? Icons.schedule
                            : Icons.cancel,
                        color: status == 'confirmed'
                            ? reportGreen
                            : status == 'draft'
                            ? Colors.orange
                            : Colors.grey,
                        size: 19,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(ReportFormat.status(status))),
                      Text(
                        ReportFormat.number(r.statusCounts[status] ?? 0),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
      const SizedBox(height: 14),
      if (widget.kind != ReportKind.consignments) ReportRows(r),
    ];
  }
}

class _FilterSheet extends StatefulWidget {
  final String? storeId, productId;
  final bool allowProduct;
  const _FilterSheet({
    this.storeId,
    this.productId,
    required this.allowProduct,
  });
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String? store = widget.storeId;
  late String? product = widget.productId;

  String _storeLabel(ReportOptions options, String id) {
    if (id.isEmpty) return 'Semua toko';
    for (final x in options.stores) {
      if (x.id == id) return x.name;
    }
    return id;
  }

  String _productLabel(ReportOptions options, String id) {
    if (id.isEmpty) return 'Semua produk';
    for (final x in options.products) {
      if (x.id == id) return x.name;
    }
    return id;
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<ReportsBloc, ReportsState>(
    builder: (context, state) {
      final options = state.options;
      return Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDE2DE),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Filter Laporan',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Tutup',
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (state.optionsStatus == ReportStatus.failure)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    const Text(
                      'Filter gagal dimuat.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                    TextButton(
                      onPressed: () => context.read<ReportsBloc>().add(
                        const ReportOptionsRequested(),
                      ),
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              )
            else if (options == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              const Text(
                'Toko',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 7),
              AppSearchDropdown<String>(
                value: store ?? '',
                items: ['', ...options.stores.map((x) => x.id)],
                label: (id) => _storeLabel(options, id),
                hint: 'Pilih Toko',
                searchHint: 'Cari nama toko...',
                onChanged: (value) =>
                    setState(() => store = value.isEmpty ? null : value),
              ),
              if (widget.allowProduct) ...[
                const SizedBox(height: 14),
                const Text(
                  'Produk',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 7),
                AppSearchDropdown<String>(
                  value: product ?? '',
                  items: ['', ...options.products.map((x) => x.id)],
                  label: (id) => _productLabel(options, id),
                  hint: 'Pilih Produk',
                  searchHint: 'Cari nama produk...',
                  onChanged: (value) =>
                      setState(() => product = value.isEmpty ? null : value),
                ),
              ],
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: options == null
                        ? null
                        : () => Navigator.pop(context, (null, null)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.muted,
                      side: const BorderSide(color: AppColors.border),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const Text(
                      'Hapus Filter',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: options == null
                        ? null
                        : () => Navigator.pop(context, (store, product)),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: const Text(
                      'Terapkan',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}
