import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_month_picker.dart';
import '../../../shared/widgets/app_swipe_tab_bar.dart';
import '../../../utils/app_assets.dart';
import '../../../utils/color.dart';
import '../../more/presentation/widgets/more_components.dart';
import '../../reports/domain/entities/report_table.dart';
import '../domain/store_payment.dart';
import 'store_payments_bloc.dart';
import 'store_payments_event.dart';
import 'store_payments_state.dart';

class StorePaymentsPage extends StatefulWidget {
  final bool initialUnpaid;
  final String? initialMonth;
  const StorePaymentsPage({
    super.key,
    this.initialUnpaid = false,
    this.initialMonth,
  });
  @override
  State<StorePaymentsPage> createState() => _StorePaymentsPageState();
}

class _StorePaymentsPageState extends State<StorePaymentsPage>
    with SingleTickerProviderStateMixin {
  static const labels = ['Semua', 'Belum Bayar', 'Parsial', 'Lunas'];
  static const statuses = ['all', 'unpaid', 'partial', 'paid'];
  late final TabController tabs;
  String? month;
  int page = 1;
  int lastTab = 0;

  @override
  void initState() {
    super.initState();
    month = widget.initialMonth;
    lastTab = widget.initialUnpaid ? 1 : 0;
    tabs = TabController(length: 4, vsync: this, initialIndex: lastTab);
    tabs.addListener(_tabChanged);
    load();
  }

  void load() => context.read<StorePaymentsBloc>().add(
    StorePaymentsListRequested(
      month: month,
      status: statuses[tabs.index],
      page: page,
    ),
  );

  void _tabChanged() {
    if (tabs.index == lastTab) return;
    lastTab = tabs.index;
    page = 1;
    load();
  }

  @override
  void dispose() {
    tabs.removeListener(_tabChanged);
    tabs.dispose();
    super.dispose();
  }

  Future<void> pickMonth() async {
    final selected = await showAppMonthPicker(
      context,
      month ?? DateTime.now().toIso8601String().substring(0, 7),
    );
    if (!mounted || selected == null) return;
    setState(() {
      month = selected;
      page = 1;
    });
    load();
  }

  Future<void> open(StoreSettlement item) async {
    await context.push('/more/store-payments/${Uri.encodeComponent(item.id)}');
    if (mounted) load();
  }

  @override
  Widget build(BuildContext context) => MoreScaffold(
    title: 'Pembayaran Toko',
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: pickMonth,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_outlined,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            month == null
                                ? 'Semua periode'
                                : ReportFormat.monthLong(month!),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down_rounded),
                      ],
                    ),
                  ),
                ),
              ),
              if (month != null)
                TextButton(
                  onPressed: () {
                    setState(() {
                      month = null;
                      page = 1;
                    });
                    load();
                  },
                  child: const Text('Semua'),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: AppSwipeTabBar(controller: tabs, labels: labels),
        ),
        Expanded(
          child: BlocBuilder<StorePaymentsBloc, StorePaymentsState>(
            builder: (context, state) {
              if (state.status == StorePaymentsStatus.loading ||
                  state.status == StorePaymentsStatus.initial) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }
              if (state.status == StorePaymentsStatus.failure) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(state.error ?? 'Tagihan belum dapat dimuat.'),
                      TextButton(
                        onPressed: load,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                );
              }
              final list = state.list;
              if (list == null || list.items.isEmpty) {
                return const AppEmptyState(
                  asset: AppAssets.emptyGeneral,
                  title: 'Belum Ada Tagihan',
                  description:
                      'Tagihan muncul setelah pengecekan dengan barang terjual dikonfirmasi.',
                );
              }
              return RefreshIndicator(
                onRefresh: () async {
                  final done = context
                      .read<StorePaymentsBloc>()
                      .stream
                      .firstWhere(
                        (s) =>
                            s.status == StorePaymentsStatus.ready ||
                            s.status == StorePaymentsStatus.failure,
                      );
                  load();
                  await done;
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  children: [
                    Text(
                      'Sisa piutang pada pilihan ini',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      ReportFormat.money(list.outstanding),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final item in list.items) ...[
                      InkWell(
                        onTap: () => open(item),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.storeName,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${item.id} · ${ReportFormat.date(item.createdAt.toIso8601String())}',
                                      style: const TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      'Sisa ${ReportFormat.money(item.outstanding)}',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                paymentStatus(item.status),
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 1, color: AppColors.border),
                    ],
                    if (list.total > 20)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: page > 1
                                ? () {
                                    setState(() => page--);
                                    load();
                                  }
                                : null,
                            child: const Text('Sebelumnya'),
                          ),
                          Text('$page'),
                          TextButton(
                            onPressed: page * 20 < list.total
                                ? () {
                                    setState(() => page++);
                                    load();
                                  }
                                : null,
                            child: const Text('Berikutnya'),
                          ),
                        ],
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}

String paymentStatus(String status) => switch (status) {
  'paid' => 'Lunas',
  'partial' => 'Parsial',
  _ => 'Belum bayar',
};
