import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_swipe_tab_bar.dart';
import '../../../utils/app_assets.dart';
import '../../../utils/color.dart';
import '../../more/presentation/widgets/more_components.dart';
import 'reminders_bloc.dart';
import 'reminders_event.dart';
import 'reminders_state.dart';

class RemindersPage extends StatefulWidget {
  final String? initialType;
  const RemindersPage({super.key, this.initialType});

  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage>
    with SingleTickerProviderStateMixin {
  static const _types = ['visit', 'expiry'];
  static const _labels = ['Kunjungan', 'Kedaluwarsa'];
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    final selectedType =
        widget.initialType ?? context.read<RemindersBloc>().state.type;
    final initialIndex = _types.indexOf(selectedType);
    _tabController = TabController(
      length: _types.length,
      initialIndex: initialIndex < 0 ? 0 : initialIndex,
      vsync: this,
    );
    _tabController.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    final type = _types[_tabController.index];
    final bloc = context.read<RemindersBloc>();
    if (bloc.state.type != type) bloc.add(RemindersTypeChanged(type));
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MoreScaffold(
    title: 'Pengingat',
    child: BlocBuilder<RemindersBloc, RemindersState>(
      builder: (context, state) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: AppSwipeTabBar(controller: _tabController, labels: _labels),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                for (final type in _types) _body(context, state, type),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _body(BuildContext context, RemindersState state, String type) {
    if (state.status == RemindersStatus.initial ||
        state.status == RemindersStatus.loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (state.status == RemindersStatus.failure) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(state.error ?? 'Pengingat belum dapat dimuat.'),
            const SizedBox(height: 16),
            SizedBox(
              width: 220,
              child: MorePrimaryButton(
                label: 'Coba Lagi',
                onPressed: () => context.read<RemindersBloc>().add(
                  const RemindersRequested(),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final items = state.items.where((item) => item.type == type).toList();
    if (items.isEmpty) {
      return AppEmptyState(
        asset: AppAssets.emptyGeneral,
        title: type == 'visit'
            ? 'Belum Ada Jadwal Kunjungan'
            : 'Belum Ada Produk Mendekati Kedaluwarsa',
        description: type == 'visit'
            ? 'Jadwal kunjungan toko akan muncul di sini.'
            : 'Pengingat produk mendekati kedaluwarsa akan muncul di sini.',
        semanticLabel: 'Ilustrasi daftar pengingat kosong',
      );
    }

    return ListView(
      key: PageStorageKey('reminders-$type'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      children: [
        MoreMenuGroup(
          children: [
            for (final reminder in items)
              MoreMenuTile(
                icon: type == 'visit'
                    ? Icons.calendar_today_outlined
                    : Icons.event_busy_outlined,
                title: reminder.storeName,
                subtitle:
                    '${reminder.productName == null ? 'Jadwal kunjungan' : '${reminder.productName} · ${reminder.quantity} unit'} · ${reminder.scheduledAt.day}/${reminder.scheduledAt.month}/${reminder.scheduledAt.year}${type == 'expiry' ? '\nProses Penarikan →' : ''}',
                onTap: type == 'expiry'
                    ? () async {
                        await context.push(
                          '/inspections/batches/${Uri.encodeComponent(reminder.id)}?mode=withdrawal',
                        );
                        if (context.mounted) {
                          context.read<RemindersBloc>().add(
                            const RemindersRequested(),
                          );
                        }
                      }
                    : null,
                trailing: Text(
                  _due(reminder.scheduledAt),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  String _due(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final days = target.difference(today).inDays;
    if (days < 0) return 'Terlewat';
    if (days == 0) return 'Hari ini';
    return '$days hari lagi';
  }
}
