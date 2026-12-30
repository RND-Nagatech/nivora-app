import 'dart:typed_data';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../setup_guide/presentation/setup_tour.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../routing/app_routes.dart';
import '../../../../shared/widgets/app_scroll_aware_header.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_multi_select_dropdown.dart';
import '../../../../shared/widgets/app_swipe_tab_bar.dart';
import '../../../../utils/app_assets.dart';
import '../../../../utils/color.dart';
import '../../domain/entities/consignment.dart';
import '../../domain/repositories/consignments_repository.dart';
import '../bloc/consignments_bloc.dart';
import '../bloc/consignments_event.dart';
import '../bloc/consignments_state.dart';

class ConsignmentsPage extends StatefulWidget {
  final VoidCallback onBack;
  final ConsignmentsRepository repository;

  const ConsignmentsPage({
    super.key,
    required this.onBack,
    required this.repository,
  });

  @override
  State<ConsignmentsPage> createState() => _ConsignmentsPageState();
}

class _ConsignmentsPageState extends State<ConsignmentsPage>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final Map<String, Future<List<int>>> _photoRequests = {};
  late final TabController _tabController;
  bool _searchOpen = false;
  Timer? _searchDebounce;

  static const _statuses = ['all', 'draft', 'confirmed', 'voided'];
  static const _labels = ['Semua', 'Draft', 'Dikonfirmasi', 'Dibatalkan'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _statuses.length, vsync: this);
    _tabController.addListener(_onTabChanged);
    context.read<ConsignmentsBloc>().add(const ConsignmentOptionsRequested());
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    _load(status: _statuses[_tabController.index]);
  }

  void _load({
    String? status,
    List<String>? storeIds,
    List<String>? productIds,
    DateTime? fromDate,
    DateTime? toDate,
    String? search,
    bool clearPeriod = false,
  }) {
    final current = context.read<ConsignmentsBloc>().state;
    context.read<ConsignmentsBloc>().add(
      ConsignmentsRequested(
        status: status ?? current.selectedStatus,
        storeIds: storeIds ?? current.selectedStoreIds,
        productIds: productIds ?? current.selectedProductIds,
        fromDate: fromDate ?? current.fromDate,
        toDate: toDate ?? current.toDate,
        search: search ?? current.search,
        clearPeriod: clearPeriod,
      ),
    );
  }

  Future<void> _openForm() async {
    final saved = await context.push<ConsignmentFormResult>(
      AppRoutes.consignmentForm,
    );
    if (saved != null && mounted) {
      _load();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Penitipan berhasil disimpan.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      if (saved.confirmed) await _openDetail(saved.id);
    }
  }

  Future<void> _openDetail(String id) async {
    await context.push<bool>(AppRoutes.consignmentDetailFor(id));
    if (mounted) _load();
  }

  Future<void> _chooseFilters(ConsignmentsState state) async {
    final options = state.options;
    final result = await showModalBottomSheet<_FilterChoice>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _FilterSheet(
        stores: options?.stores ?? const <ConsignmentStoreOption>[],
        products: options?.products ?? const <ConsignmentProductOption>[],
        storeIds: state.selectedStoreIds,
        productIds: state.selectedProductIds,
        fromDate: state.fromDate,
        toDate: state.toDate,
      ),
    );
    if (result == null || !mounted) return;
    context.read<ConsignmentsBloc>().add(
      ConsignmentsRequested(
        status: state.selectedStatus,
        storeIds: result.storeIds,
        productIds: result.productIds,
        fromDate: result.range?.start,
        toDate: result.range?.end,
        search: state.search,
        clearPeriod: result.range == null,
      ),
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ConsignmentsBloc, ConsignmentsState>(
        builder: (context, state) => Column(
          children: [
            AppScrollAwareHeader(
              controller: _scrollController,
              child: ColoredBox(
                color: Colors.white,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 18, 5),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: widget.onBack,
                            icon: const Icon(Icons.arrow_back_ios_new_rounded),
                          ),
                          const SizedBox(width: 4),
                          const Expanded(
                            child: Text(
                              'Penitipan Barang',
                              style: appHeaderTitleStyle,
                            ),
                          ),
                          IconButton(
                            onPressed: () =>
                                setState(() => _searchOpen = !_searchOpen),
                            tooltip: 'Cari penitipan',
                            icon: const Icon(
                              Icons.search,
                              size: 27,
                              color: AppColors.primary,
                            ),
                          ),
                          IconButton(
                            onPressed: () => _chooseFilters(state),
                            tooltip: 'Filter penitipan',
                            icon: const Icon(
                              Icons.tune_rounded,
                              size: 25,
                              color: AppColors.primary,
                            ),
                          ),
                          SetupTourAnchor(
                            id: 'entry-consignment',
                            child: InkWell(
                              onTap: _openForm,
                              borderRadius: BorderRadius.circular(24),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.add,
                                  color: Colors.white,
                                  size: 30,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_searchOpen)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) {
                            _searchDebounce?.cancel();
                            _searchDebounce = Timer(
                              const Duration(milliseconds: 300),
                              () {
                                if (mounted) _load(search: value);
                              },
                            );
                          },
                          decoration: InputDecoration(
                            hintText: 'Cari toko atau nomor penitipan',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: IconButton(
                              onPressed: () {
                                _searchController.clear();
                                _load(search: '');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                            isDense: true,
                            filled: true,
                            fillColor: const Color(0xFFF7F9F6),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                        ),
                      ),
                    AppSwipeTabBar(controller: _tabController, labels: _labels),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: List.generate(
                  _statuses.length,
                  (index) => _body(state, _statuses[index]),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _body(ConsignmentsState state, String status) {
    final current = status == state.selectedStatus;
    if (!current) return const SizedBox.shrink();
    final items = state.items;
    if (state.status == ConsignmentsStatus.loading ||
        state.status == ConsignmentsStatus.initial) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.status == ConsignmentsStatus.failure) {
      return _refresh(status, [
        const SizedBox(height: 110),
        const Icon(Icons.cloud_off_outlined, size: 44, color: AppColors.muted),
        const SizedBox(height: 12),
        Text(
          state.error ?? 'Daftar penitipan belum dapat dimuat.',
          textAlign: TextAlign.center,
        ),
        TextButton(
          onPressed: () => _load(status: status),
          child: const Text('Coba lagi'),
        ),
      ]);
    }
    return LayoutBuilder(
      builder: (context, constraints) => RefreshIndicator(
        onRefresh: () async => _load(status: status),
        child: ListView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
          children: [
            _summary(state),
            const SizedBox(height: 6),
            if (items.isEmpty)
              SizedBox(
                height: math.max(420, constraints.maxHeight - 100),
                child: Center(child: _emptyContent()),
              ),
            if (items.isNotEmpty) ...[
              for (final item in items) _consignmentCard(item),
              if (items.length < state.total)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: state.loadingMore
                        ? const CircularProgressIndicator()
                        : TextButton(
                            onPressed: () => context
                                .read<ConsignmentsBloc>()
                                .add(const ConsignmentsNextPageRequested()),
                            child: const Text('Muat lebih banyak'),
                          ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _emptyContent() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const AppEmptyIllustration(
          asset: AppAssets.emptyPenitipan,
          semanticLabel: 'Ilustrasi penitipan kosong',
        ),
        const SizedBox(height: 16),
        const Text(
          'Belum Ada Penitipan',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 12),
        const Text(
          'Belum ada data penitipan. Mulai tambahkan penitipan untuk mencatat produk yang dititipkan ke mitra toko.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: AppColors.muted, height: 1.45),
        ),
        const SizedBox(height: 28),
        OutlinedButton.icon(
          onPressed: _openForm,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.primary, width: 1.5),
            minimumSize: const Size(230, 50),
            shape: const StadiumBorder(),
          ),
          icon: const Icon(Icons.add),
          label: const Text(
            'Tambah Penitipan',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );

  Widget _refresh(String status, List<Widget> children) => RefreshIndicator(
    onRefresh: () async => _load(status: status),
    child: ListView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      children: children,
    ),
  );

  Widget _summary(ConsignmentsState state) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Color(0xFFE5E9E6))),
    ),
    child: Row(
      children: [
        Expanded(
          child: _metric(
            Icons.view_in_ar_outlined,
            'Total Penitipan',
            '${state.summary.totalConsignments}',
          ),
        ),
        const SizedBox(
          height: 64,
          child: VerticalDivider(width: 1, color: Color(0xFFBEC6C0)),
        ),
        Expanded(
          child: _metric(
            Icons.layers_outlined,
            'Total Unit',
            '${state.summary.totalQty}',
          ),
        ),
        const SizedBox(
          height: 64,
          child: VerticalDivider(width: 1, color: Color(0xFFBEC6C0)),
        ),
        Expanded(
          child: _metric(
            Icons.sell_outlined,
            'Nilai Barang',
            _rupiah(state.summary.totalValue),
          ),
        ),
      ],
    ),
  );

  Widget _metric(IconData icon, String title, String value) => Column(
    children: [
      Icon(icon, color: AppColors.primary, size: 24),
      const SizedBox(height: 4),
      Text(
        title,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, color: Color(0xFF323A35)),
      ),
      const SizedBox(height: 3),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          maxLines: 1,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Color(0xFF111613),
          ),
        ),
      ),
    ],
  );

  Widget _consignmentCard(Consignment item) {
    final color = switch (item.status) {
      'confirmed' => AppColors.primary,
      'draft' => const Color(0xFFB96800),
      _ => const Color(0xFF5C6260),
    };
    final label = switch (item.status) {
      'confirmed' => 'Dikonfirmasi',
      'draft' => 'Draft',
      _ => 'Dibatalkan',
    };
    final date = DateTime.tryParse(item.consignmentDate)?.toLocal();
    final expiry = item.nearestExpiry == null
        ? null
        : DateTime.tryParse(item.nearestExpiry!)?.toLocal();
    return InkWell(
      onTap: () => _openDetail(item.id),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFE1E5E2))),
        ),
        child: Row(
          children: [
            Container(
              width: 66,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFFF3F6F3),
                borderRadius: BorderRadius.circular(14),
              ),
              child: item.firstItem?.hasPhoto == true
                  ? _productPhoto(item.firstItem!.productId)
                  : const Icon(
                      Icons.view_in_ar_outlined,
                      color: AppColors.primary,
                      size: 32,
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.storeNameSnapshot,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    item.documentNo,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, size: 15),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          _dateLabel(date),
                          style: const TextStyle(fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.widgets_outlined, size: 15),
                      const SizedBox(width: 5),
                      Text(
                        '${item.itemCount} produk  •  ${item.totalQty} unit',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                  if (item.firstItem != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      '${item.firstItem!.productName} · ${_rupiah(item.firstItem!.unitPrice)} × ${item.firstItem!.quantity}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 4),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: color,
                    fontSize: 13,
                  ),
                ),
                if (item.status == 'confirmed' && expiry != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        _expiryLabel(expiry),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF3B453F),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 5),
                const Icon(Icons.chevron_right_rounded, size: 22),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _dateLabel(DateTime? date) => date == null
      ? 'Tanggal tidak tersedia'
      : '${date.day} ${_month(date.month)} ${date.year}';
  String _expiryLabel(DateTime expiry) {
    final days = DateTime(
      expiry.year,
      expiry.month,
      expiry.day,
    ).difference(DateTime.now()).inDays;
    if (days < 0) return 'Lewat ${days.abs()} hari';
    if (days == 0) return 'Hari ini';
    return '$days hari lagi';
  }

  String _month(int month) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ][month - 1];
  String _rupiah(int amount) =>
      'Rp${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

  Widget _productPhoto(String productId) {
    final request = _photoRequests.putIfAbsent(
      productId,
      () => widget.repository.photo(productId),
    );
    return FutureBuilder<List<int>>(
      future: request,
      builder: (context, snapshot) => snapshot.hasData
          ? ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(
                Uint8List.fromList(snapshot.data!),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.view_in_ar_outlined,
                  color: AppColors.primary,
                  size: 32,
                ),
              ),
            )
          : const Icon(
              Icons.view_in_ar_outlined,
              color: AppColors.primary,
              size: 32,
            ),
    );
  }
}

class _FilterChoice {
  final List<String> storeIds;
  final List<String> productIds;
  final DateTimeRange? range;

  const _FilterChoice({
    required this.storeIds,
    required this.productIds,
    required this.range,
  });
}

class _FilterSheet extends StatefulWidget {
  final List<ConsignmentStoreOption> stores;
  final List<ConsignmentProductOption> products;
  final List<String> storeIds;
  final List<String> productIds;
  final DateTime? fromDate;
  final DateTime? toDate;

  const _FilterSheet({
    required this.stores,
    required this.products,
    required this.storeIds,
    required this.productIds,
    required this.fromDate,
    required this.toDate,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late List<String> _storeIds;
  late List<String> _productIds;
  DateTime? _fromDate;
  DateTime? _toDate;

  String _storeLabel(String id) {
    for (final store in widget.stores) {
      if (store.id == id) return store.name;
    }
    return id;
  }

  String _productLabel(String id) {
    for (final product in widget.products) {
      if (product.id == id) return product.name;
    }
    return id;
  }

  @override
  void initState() {
    super.initState();
    _storeIds = [...widget.storeIds];
    _productIds = [...widget.productIds];
    _fromDate = widget.fromDate;
    _toDate = widget.toDate;
  }

  Future<void> _chooseDateRange() async {
    final result = await showModalBottomSheet<_DateRangeChoice>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _DateRangePickerSheet(
        initialRange: _fromDate == null
            ? null
            : DateTimeRange(start: _fromDate!, end: _toDate ?? _fromDate!),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _fromDate = result.cleared ? null : result.range?.start;
      _toDate = result.cleared ? null : result.range?.end;
    });
  }

  String _dateLabel(DateTime? value) => value == null
      ? 'Pilih tanggal'
      : '${value.day.toString().padLeft(2, '0')} ${_month(value.month)} ${value.year}';

  String _month(int month) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ][month - 1];

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      8,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 16,
    ),
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * .78,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFD8DED9),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Filter Penitipan',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _FilterFieldLabel('Toko'),
                  AppMultiSelectDropdown<String>(
                    items: widget.stores.map((item) => item.id).toList(),
                    selected: _storeIds,
                    label: _storeLabel,
                    title: 'Pilih Toko',
                    searchHint: 'Cari nama toko...',
                    emptyLabel: 'Semua toko',
                    onChanged: (value) => setState(() => _storeIds = value),
                  ),
                  const SizedBox(height: 14),
                  const _FilterFieldLabel('Produk'),
                  AppMultiSelectDropdown<String>(
                    items: widget.products.map((item) => item.id).toList(),
                    selected: _productIds,
                    label: _productLabel,
                    title: 'Pilih Produk',
                    searchHint: 'Cari nama produk...',
                    emptyLabel: 'Semua produk',
                    onChanged: (value) => setState(() => _productIds = value),
                  ),
                  const SizedBox(height: 18),
                  const _FilterFieldLabel('Tanggal Penitipan'),
                  InkWell(
                    onTap: _chooseDateRange,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 54,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFD7DADD)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.date_range_outlined,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _fromDate == null
                                  ? 'Semua tanggal'
                                  : '${_dateLabel(_fromDate)} – ${_dateLabel(_toDate)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _fromDate == null
                                    ? AppColors.muted
                                    : AppColors.ink,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(
                    context,
                    const _FilterChoice(
                      storeIds: [],
                      productIds: [],
                      range: null,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.muted,
                    side: const BorderSide(color: AppColors.border),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text('Hapus filter'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(
                    context,
                    _FilterChoice(
                      storeIds: _storeIds,
                      productIds: _productIds,
                      range: _fromDate == null
                          ? null
                          : DateTimeRange(
                              start: _fromDate!,
                              end: _toDate ?? _fromDate!,
                            ),
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text('Terapkan'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _FilterFieldLabel extends StatelessWidget {
  final String label;
  const _FilterFieldLabel(this.label);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      label,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    ),
  );
}

class _DateRangeChoice {
  final DateTimeRange? range;
  final bool cleared;

  const _DateRangeChoice(this.range, {this.cleared = false});
}

class _DateRangePickerSheet extends StatefulWidget {
  final DateTimeRange? initialRange;

  const _DateRangePickerSheet({this.initialRange});

  @override
  State<_DateRangePickerSheet> createState() => _DateRangePickerSheetState();
}

class _DateRangePickerSheetState extends State<_DateRangePickerSheet> {
  late DateTime? _start = widget.initialRange?.start;
  late DateTime? _end = widget.initialRange?.end;
  bool _choosingStart = true;

  DateTime get _focusDate => _choosingStart
      ? (_start ?? DateTime.now())
      : (_end ?? _start ?? DateTime.now());

  String _label(DateTime? value) => value == null
      ? 'Pilih tanggal'
      : '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  void _select(DateTime value) {
    setState(() {
      if (_choosingStart) {
        _start = value;
        if (_end != null && _end!.isBefore(value)) _end = value;
      } else {
        _end = value;
        if (_start != null && value.isBefore(_start!)) _start = value;
      }
    });
  }

  void _applyDateRange() {
    final start = _start;
    if (start == null) return;
    Navigator.pop(
      context,
      _DateRangeChoice(DateTimeRange(start: start, end: _end ?? start)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final firstDate = DateTime(now.year - 5);
    final lastDate = DateTime(now.year + 2, 12, 31);
    final focus = _focusDate.isBefore(firstDate)
        ? firstDate
        : _focusDate.isAfter(lastDate)
        ? lastDate
        : _focusDate;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFD8DED9),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Pilih Rentang Tanggal',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _RangeDateButton(
                    label: 'Dari',
                    value: _label(_start),
                    selected: _choosingStart,
                    onTap: () => setState(() => _choosingStart = true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _RangeDateButton(
                    label: 'Sampai',
                    value: _label(_end),
                    selected: !_choosingStart,
                    onTap: () => setState(() => _choosingStart = false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Expanded(
              child: _FilterCalendar(
                key: ValueKey('${focus.year}-${focus.month}-$_choosingStart'),
                focusedDate: focus,
                startDate: _start,
                endDate: _end,
                firstDate: firstDate,
                lastDate: lastDate,
                onSelected: _select,
              ),
            ),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(
                    context,
                    const _DateRangeChoice(null, cleared: true),
                  ),
                  child: const Text('Hapus'),
                ),
                const Spacer(),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _start == null ? null : _applyDateRange,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                  ),
                  child: const Text('Pakai tanggal'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterCalendar extends StatefulWidget {
  final DateTime focusedDate;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime> onSelected;

  const _FilterCalendar({
    super.key,
    required this.focusedDate,
    required this.startDate,
    required this.endDate,
    required this.firstDate,
    required this.lastDate,
    required this.onSelected,
  });

  @override
  State<_FilterCalendar> createState() => _FilterCalendarState();
}

class _FilterCalendarState extends State<_FilterCalendar> {
  late DateTime _month = DateTime(
    widget.focusedDate.year,
    widget.focusedDate.month,
  );

  static const _months = [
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
  static const _weekdays = ['M', 'S', 'S', 'R', 'K', 'J', 'S'];

  bool get _canPrevious =>
      _month.isAfter(DateTime(widget.firstDate.year, widget.firstDate.month));

  bool get _canNext =>
      _month.isBefore(DateTime(widget.lastDate.year, widget.lastDate.month));

  DateTime _moveMonth(int amount) =>
      DateTime(_month.year, _month.month + amount);

  bool _sameDay(DateTime? left, DateTime right) =>
      left != null &&
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;

  bool _inRange(DateTime day) {
    final start = widget.startDate;
    final end = widget.endDate;
    if (start == null || end == null) return false;
    final normalized = DateTime(day.year, day.month, day.day);
    return !normalized.isBefore(DateTime(start.year, start.month, start.day)) &&
        !normalized.isAfter(DateTime(end.year, end.month, end.day));
  }

  @override
  Widget build(BuildContext context) {
    final firstWeekday = DateTime(_month.year, _month.month, 1).weekday % 7;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final cellCount = ((firstWeekday + daysInMonth + 6) ~/ 7) * 7;
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              onPressed: _canPrevious
                  ? () => setState(() => _month = _moveMonth(-1))
                  : null,
              tooltip: 'Bulan sebelumnya',
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Text(
                '${_months[_month.month - 1]} ${_month.year}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              onPressed: _canNext
                  ? () => setState(() => _month = _moveMonth(1))
                  : null,
              tooltip: 'Bulan berikutnya',
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            for (final weekday in _weekdays)
              Expanded(
                child: Center(
                  child: Text(
                    weekday,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Expanded(
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: cellCount,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.12,
            ),
            itemBuilder: (context, index) {
              final dayNumber = index - firstWeekday + 1;
              if (dayNumber < 1 || dayNumber > daysInMonth) {
                return const SizedBox.shrink();
              }
              final date = DateTime(_month.year, _month.month, dayNumber);
              final outOfBounds =
                  date.isBefore(widget.firstDate) ||
                  date.isAfter(widget.lastDate);
              final isStart = _sameDay(widget.startDate, date);
              final isEnd = _sameDay(widget.endDate, date);
              final isRange = _inRange(date);
              return Semantics(
                button: true,
                selected: isStart || isEnd,
                label:
                    '${dayNumber.toString()} ${_months[_month.month - 1]} ${_month.year}',
                child: InkWell(
                  onTap: outOfBounds ? null : () => widget.onSelected(date),
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    decoration: BoxDecoration(
                      color: isStart || isEnd
                          ? AppColors.primary
                          : isRange
                          ? AppColors.softGreen
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$dayNumber',
                      style: TextStyle(
                        color: outOfBounds
                            ? AppColors.border
                            : isStart || isEnd
                            ? Colors.white
                            : AppColors.ink,
                        fontSize: 13,
                        fontWeight: isStart || isEnd
                            ? FontWeight.w800
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RangeDateButton extends StatelessWidget {
  final String label;
  final String value;
  final bool selected;
  final VoidCallback onTap;

  const _RangeDateButton({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: selected ? AppColors.softGreen : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}
