import '../../../setup_guide/presentation/setup_tour.dart';
import '../../../setup_guide/presentation/setup_guide_host.dart';
import '../../../setup_guide/presentation/setup_guide_bloc.dart';
import '../../../../routing/app_router.dart';
import '../../../../routing/app_routes.dart';
import '../../../penitipan/domain/entities/consignment.dart';
import 'package:go_router/go_router.dart';
import '../../../reports/presentation/bloc/reports_bloc.dart';
import '../../../reports/presentation/bloc/reports_event.dart';
import '../../../reports/presentation/pages/reports_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../shared/widgets/app_scroll_aware_header.dart';
import '../../../../shared/widgets/app_system_ui.dart';
import '../../../../shared/widgets/app_month_picker.dart';
import '../../../../utils/app_assets.dart';
import '../../../../utils/color.dart';
import '../../../business/domain/business_profile.dart';
import '../../domain/entities/dashboard.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';
import '../widgets/sales_chart.dart';
import '../widgets/sales_hero.dart';
import '../../../products/domain/repositories/products_repository.dart';
import '../../../products/presentation/bloc/products_bloc.dart';
import '../../../products/presentation/bloc/products_event.dart';
import '../../../products/presentation/pages/products_page.dart';
import '../../../penitipan/presentation/bloc/consignments_bloc.dart';
import '../../../penitipan/presentation/bloc/consignments_event.dart';
import '../../../penitipan/presentation/pages/consignments_page.dart';
import '../../../penitipan/domain/repositories/consignments_repository.dart';
import '../../../more/presentation/pages/more_page.dart';
import '../../../../utils/injector.dart';

enum _Section {
  home,
  products,
  consignments,
  reports,
  more,
  withdrawals,
  notifications,
}

class HomePage extends StatefulWidget {
  final VoidCallback onLogout;
  final String userName;
  final String email;
  final String? notice;
  final bool busy;
  final ProductsRepository productsRepository;
  final bool openConsignments;
  final String? initialSection;
  final BusinessRepository businessRepository;
  const HomePage({
    super.key,
    required this.onLogout,
    required this.userName,
    required this.email,
    this.notice,
    this.busy = false,
    required this.productsRepository,
    required this.businessRepository,
    this.openConsignments = false,
    this.initialSection,
  });
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with RouteAware {
  final ScrollController _scrollController = ScrollController();
  Uint8List? _logo;
  late _Section section = switch (widget.initialSection) {
    'products' => _Section.products,
    'consignments' => _Section.consignments,
    'more' => _Section.more,
    _ => widget.openConsignments ? _Section.consignments : _Section.home,
  };
  int chartDays = 30;

  @override
  void initState() {
    super.initState();
    _loadLogo();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) routeObserver.subscribe(this, route);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didPopNext() {
    // Kembali dari halaman lain (mis. pengaturan profil usaha):
    // muat ulang logo agar perubahan langsung tampil di header.
    _loadLogo();
  }

  Future<void> _loadLogo() async {
    Uint8List? logo;
    try {
      logo = await widget.businessRepository.logo();
    } catch (_) {
      /* Gagal memuat logo: pertahankan ikon toko bawaan. */
    }
    if (!mounted) return;
    setState(() => _logo = logo);
  }

  void _open(_Section target) {
    setState(() => section = target);
    if (target == _Section.home) {
      final bloc = context.read<HomeBloc>();
      context.read<SetupGuideBloc>().add(const SetupGuideRequested());
      bloc.add(HomeRequested(bloc.state.month));
    }
  }

  Future<void> _pickMonth(String selected) async {
    final choice = await showAppMonthPicker(context, selected);
    if (choice != null && mounted) {
      context.read<HomeBloc>().add(HomeRequested(choice));
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: section == _Section.home
        ? AppSystemUi.darkCanvas
        : AppSystemUi.lightCanvas,
    child: PopScope(
      canPop: section == _Section.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && section != _Section.home) _open(_Section.home);
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: section == _Section.home
            ? _home()
            : SafeArea(
                bottom: false,
                child: section == _Section.products
                    ? BlocProvider(
                        create: (_) =>
                            getIt<ProductsBloc>()
                              ..add(const ProductsRequested()),
                        child: ProductsPage(
                          onBack: () => _open(_Section.home),
                          repository: widget.productsRepository,
                          userName: widget.userName,
                        ),
                      )
                    : section == _Section.consignments
                    ? BlocProvider(
                        create: (_) =>
                            getIt<ConsignmentsBloc>()
                              ..add(const ConsignmentsRequested()),
                        child: ConsignmentsPage(
                          onBack: () => _open(_Section.home),
                          repository: getIt<ConsignmentsRepository>(),
                        ),
                      )
                    : section == _Section.reports
                    ? BlocProvider(
                        create: (_) => getIt<ReportsBloc>()
                          ..add(
                            ReportOpened(
                              null,
                              context.read<HomeBloc>().state.month,
                            ),
                          ),
                        child: ReportsPage(onBack: () => _open(_Section.home)),
                      )
                    : section == _Section.more
                    ? MorePage(
                        userName: widget.userName,
                        email: widget.email,
                        businessRepository: widget.businessRepository,
                        month: context.read<HomeBloc>().state.month,
                        businessName: context
                            .read<HomeBloc>()
                            .state
                            .dashboard
                            ?.businessName,
                        onLogout: widget.onLogout,
                        busy: widget.busy,
                      )
                    : _placeholder(),
              ),
        bottomNavigationBar: _bottomNavigation(),
      ),
    ),
  );

  Widget _home() => BlocBuilder<HomeBloc, HomeState>(
    builder: (context, state) {
      final data = state.dashboard;
      if (data == null && state.status == HomeStatus.loading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (data == null && state.status == HomeStatus.failure) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(state.error ?? 'Ringkasan belum dapat dimuat.'),
              if (state.errorCode == 'SUBSCRIPTION_REQUIRED')
                TextButton(
                  onPressed: () => context.push('/more/subscription'),
                  child: const Text('Lihat paket langganan'),
                ),
              TextButton(
                onPressed: () =>
                    context.read<HomeBloc>().add(HomeRequested(state.month)),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        );
      }
      if (data == null) return const SizedBox.shrink();
      final screenWidth = MediaQuery.sizeOf(context).width;
      final statusBarHeight = MediaQuery.paddingOf(context).top;
      final aspectHeaderHeight = screenWidth * (881 / 1785);
      final headerHeight = aspectHeaderHeight < statusBarHeight + 168
          ? statusBarHeight + 168
          : aspectHeaderHeight;
      return Column(
        children: [
          AppScrollAwareHeader(
            controller: _scrollController,
            child: _homeHeader(data, state.month, headerHeight),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                final bloc = context.read<HomeBloc>();
                context.read<SetupGuideBloc>().add(const SetupGuideRequested());
                bloc.add(HomeRequested(state.month));
                await bloc.stream.firstWhere(
                  (next) =>
                      next.status == HomeStatus.ready ||
                      next.status == HomeStatus.failure,
                );
              },
              child: ListView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  24 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  const SetupGuideBanner(),
                  if (widget.notice != null) ...[
                    _message(widget.notice!),
                    const SizedBox(height: 14),
                  ],
                  if (state.status == HomeStatus.failure) ...[
                    _message(state.error ?? 'Gagal memperbarui ringkasan.'),
                    const SizedBox(height: 14),
                  ],
                  SalesHero(
                    totalSalesLabel: _rupiah(data.totalSales),
                    growthPercent: data.growthPercent,
                    amountVisible: state.salesAmountVisible,
                    onToggleAmountVisibility: () => context
                        .read<HomeBloc>()
                        .add(const SalesAmountVisibilityToggled()),
                  ),
                  const SizedBox(height: 14),
                  _metrics(data),
                  const SizedBox(height: 24),
                  _heading(
                    'Akses Cepat',
                    'Lihat Semua',
                    () => _open(_Section.more),
                  ),
                  const SizedBox(height: 18),
                  _quickActions(),
                  const SizedBox(height: 20),
                  const Divider(height: 1),
                  const SizedBox(height: 20),
                  InkWell(
                    onTap: () => _open(_Section.products),
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(
                      AppAssets.homeBanner,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _heading(
                    'Performa Penjualan',
                    '$chartDays Hari',
                    () => setState(() => chartDays = chartDays == 30 ? 7 : 30),
                    icon: Icons.keyboard_arrow_down,
                  ),
                  const SizedBox(height: 10),
                  _performance(data),
                  const SizedBox(height: 22),
                  _heading(
                    'Aktivitas Terbaru',
                    'Lihat Semua',
                    () => _open(_Section.reports),
                  ),
                  const SizedBox(height: 8),
                  _activities(data.activities),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _homeHeader(Dashboard data, String month, double headerHeight) =>
      SizedBox(
        height: headerHeight,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              AppAssets.homeHeader,
              width: double.infinity,
              fit: BoxFit.fill,
              alignment: Alignment.topCenter,
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.paddingOf(context).top + 14,
                20,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _logo == null
                            ? Padding(
                                padding: const EdgeInsets.all(8),
                                child: Image.asset(
                                  AppAssets.homeStore,
                                  fit: BoxFit.contain,
                                ),
                              )
                            : Image.memory(
                                _logo!,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Halo, ${widget.userName.split(' ').first} 👋',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              data.businessName ?? 'Usaha belum disiapkan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withValues(alpha: .78),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => context.push('/more/notifications'),
                        tooltip: 'Notifikasi',
                        icon: const Icon(
                          Icons.notifications_none_rounded,
                          size: 30,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _monthSelector(month),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _monthSelector(String month) => InkWell(
    onTap: () => _pickMonth(month),
    borderRadius: BorderRadius.circular(16),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: _cardDecoration(radius: 16),
      child: Row(
        children: [
          const Icon(Icons.calendar_month_outlined, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              _monthLabel(month),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          const Icon(Icons.keyboard_arrow_down_rounded),
        ],
      ),
    ),
  );

  Widget _metrics(Dashboard data) => Container(
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
    decoration: _cardDecoration(),
    child: Row(
      children: [
        _metric(
          'Produk Terjual',
          '${data.soldUnits} unit',
          AppAssets.homeReceivable,
          _Section.reports,
          onTap: () => context.push(
            '/reports/sales-products?month=${context.read<HomeBloc>().state.month}',
          ),
        ),
        const SizedBox(height: 48, child: VerticalDivider(width: 8)),
        _metric(
          'Produk Dititipkan',
          '${data.consignedQty} unit',
          AppAssets.homeProduct,
          _Section.consignments,
        ),
        const SizedBox(height: 48, child: VerticalDivider(width: 8)),
        _metric(
          'Masa Kedaluwarsa',
          '${data.expiringBatchCount} batch',
          AppAssets.homeExpiry,
          _Section.consignments,
          danger: data.expiringBatchCount > 0,
          onTap: () => context.push('/more/reminders?type=expiry'),
        ),
      ],
    ),
  );

  Widget _metric(
    String label,
    String value,
    String asset,
    _Section target, {
    bool danger = false,
    VoidCallback? onTap,
  }) => Expanded(
    child: InkWell(
      onTap: onTap ?? () => _open(target),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(asset, width: 27, height: 27, fit: BoxFit.contain),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: danger ? AppColors.danger : Colors.black,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _heading(
    String title,
    String action,
    VoidCallback onTap, {
    IconData icon = Icons.arrow_forward,
  }) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: Colors.black,
          ),
        ),
      ),
      InkWell(
        onTap: onTap,
        child: Row(
          children: [
            Text(
              action,
              style: const TextStyle(
                color: Color(0xFF098B2B),
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 3),
            Icon(icon, color: const Color(0xFF098B2B), size: 18),
          ],
        ),
      ),
    ],
  );

  Widget _quickActions() => Row(
    children: [
      _quick(
        'Titip Produk',
        AppAssets.homeProduct,
        _Section.consignments,
        onTap: _openConsignmentForm,
      ),
      _quick(
        'Penjualan',
        AppAssets.homeRegister,
        _Section.consignments,
        onTap: () => _openInspection('sales'),
      ),
      _quick(
        'Penarikan',
        AppAssets.homeConsignment,
        _Section.withdrawals,
        onTap: () => _openInspection('withdrawal'),
      ),
      _quick('Laporan', AppAssets.homeReport, _Section.reports),
    ],
  );
  Future<void> _openInspection(String mode) async {
    await context.push('/inspections?mode=$mode');
    if (!mounted) return;
    final bloc = context.read<HomeBloc>();
    bloc.add(HomeRequested(bloc.state.month));
  }

  Future<void> _openConsignmentForm() async {
    final saved = await context.push<ConsignmentFormResult>(
      AppRoutes.consignmentForm,
    );
    if (!mounted || saved == null) return;
    final bloc = context.read<HomeBloc>();
    bloc.add(HomeRequested(bloc.state.month));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Penitipan berhasil disimpan.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _quick(
    String label,
    String asset,
    _Section target, {
    VoidCallback? onTap,
  }) => Expanded(
    child: InkWell(
      onTap: onTap ?? () => _open(target),
      borderRadius: BorderRadius.circular(14),
      child: Column(
        children: [
          Image.asset(asset, width: 56, height: 55, fit: BoxFit.contain),
          const SizedBox(height: 5),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            style: const TextStyle(
              color: Colors.black,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _performance(Dashboard data) => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
    decoration: _cardDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              _rupiah(data.totalSales),
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: Colors.black,
              ),
            ),
            const SizedBox(width: 8),
            if (data.growthPercent != null)
              Text(
                '${data.growthPercent! >= 0 ? '+' : ''}${data.growthPercent}%',
                style: TextStyle(
                  color: data.growthPercent! >= 0
                      ? const Color(0xFF0C9D28)
                      : AppColors.danger,
                  fontWeight: FontWeight.w800,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        SalesChart(sales: data.salesTrend, month: data.month, days: chartDays),
      ],
    ),
  );

  Widget _activities(List<DashboardActivity> activities) {
    if (activities.isEmpty) return _message('Belum ada aktivitas transaksi.');
    return Column(
      children: [
        for (final item in activities) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: item.type == 'sale'
                  ? const Color(0xFFE3FAE8)
                  : const Color(0xFFFFF7D8),
              child: Icon(
                item.type == 'sale'
                    ? Icons.shopping_cart_outlined
                    : Icons.view_in_ar_outlined,
                color: item.type == 'sale'
                    ? const Color(0xFF0A9E29)
                    : const Color(0xFFEDA800),
              ),
            ),
            title: Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              _activityDate(item.occurredAt),
              style: const TextStyle(fontSize: 11),
            ),
            trailing: item.amount == null
                ? null
                : Text(
                    _rupiah(item.amount!),
                    style: const TextStyle(
                      color: Color(0xFF089D26),
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
            onTap: () => _open(
              item.type == 'sale' ? _Section.reports : _Section.consignments,
            ),
          ),
          const Divider(height: 1),
        ],
      ],
    );
  }

  Widget _placeholder() {
    final title = switch (section) {
      _Section.products => 'Produk',
      _Section.consignments => 'Penitipan',
      _Section.reports => 'Laporan',
      _Section.more => 'Lainnya',
      _Section.withdrawals => 'Penarikan Produk',
      _Section.notifications => 'Notifikasi',
      _Section.home => 'Beranda',
    };
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            if (section == _Section.withdrawals ||
                section == _Section.notifications)
              IconButton(
                onPressed: () => _open(_Section.home),
                icon: const Icon(Icons.arrow_back),
              ),
            Text(
              title,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 28),
        _message('Fitur $title sedang disiapkan.'),
        if (section == _Section.more) ...[
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: widget.busy ? null : widget.onLogout,
            child: Text(widget.busy ? 'Memproses…' : 'Keluar'),
          ),
        ],
      ],
    );
  }

  Widget _bottomNavigation() {
    final current = section == _Section.withdrawals
        ? _Section.consignments
        : section == _Section.notifications
        ? _Section.home
        : section;
    const items = [
      (_Section.home, 'Beranda', Icons.home_rounded),
      (_Section.products, 'Produk', Icons.view_in_ar_outlined),
      (_Section.consignments, 'Penitipan', Icons.assignment_turned_in_outlined),
      (_Section.reports, 'Laporan', Icons.bar_chart_rounded),
      (_Section.more, 'Lainnya', Icons.grid_view_rounded),
    ];
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Color(0x1A000000),
              blurRadius: 20,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            for (final item in items)
              Expanded(
                child: SetupTourAnchor(
                  id: 'nav-${item.$1.name}',
                  child: InkWell(
                    onTap: () => _open(item.$1),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: current == item.$1
                            ? const Color(0xFFE2F9E3)
                            : null,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (item.$1 == _Section.products)
                            Transform.scale(
                              // The product asset has wide transparent margins.
                              // Keep the slot at 25dp and scale only its paint.
                              scale: 1.65,
                              child: Image.asset(
                                AppAssets.homeProduct,
                                width: 25,
                                height: 25,
                                fit: BoxFit.contain,
                                color: current == item.$1
                                    ? const Color(0xFF008D20)
                                    : const Color(0xFF606167),
                                colorBlendMode: BlendMode.srcIn,
                              ),
                            )
                          else
                            Icon(
                              item.$3,
                              color: current == item.$1
                                  ? const Color(0xFF008D20)
                                  : const Color(0xFF606167),
                              size: 25,
                            ),
                          const SizedBox(height: 2),
                          FittedBox(
                            child: Text(
                              item.$2,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: current == item.$1
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: current == item.$1
                                    ? const Color(0xFF008D20)
                                    : const Color(0xFF606167),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static Widget _message(String value) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _cardDecoration(),
    child: Text(
      value,
      style: const TextStyle(color: Color(0xFF606B62), fontSize: 13),
    ),
  );
  static BoxDecoration _cardDecoration({double radius = 22}) => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: const Color(0xFFE6E9E5)),
    boxShadow: const [
      BoxShadow(color: Color(0x12000000), blurRadius: 14, offset: Offset(0, 5)),
    ],
  );
  static String _rupiah(int value) {
    final digits = value.abs().toString();
    final chunks = <String>[];
    for (var end = digits.length; end > 0; end -= 3) {
      chunks.insert(0, digits.substring(end - 3 < 0 ? 0 : end - 3, end));
    }
    return '${value < 0 ? '-' : ''}Rp${chunks.join('.')}';
  }

  static const _monthNames = [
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
  static String _monthLabel(String month) {
    final parts = month.split('-');
    return '${_monthNames[int.parse(parts[1]) - 1]} ${parts[0]}';
  }

  static String _activityDate(DateTime value) {
    final local = value.toLocal();
    final now = DateTime.now();
    final date =
        local.year == now.year &&
            local.month == now.month &&
            local.day == now.day
        ? 'Hari ini'
        : '${local.day} ${_monthNames[local.month - 1]}';
    return '$date, ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}
