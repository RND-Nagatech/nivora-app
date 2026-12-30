import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../utils/color.dart';
import '../../../utils/app_assets.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../more/presentation/widgets/more_components.dart';
import '../../reminders/domain/reminder.dart';
import '../../reminders/presentation/reminders_bloc.dart';
import '../../reminders/presentation/reminders_event.dart';
import '../../reminders/presentation/reminders_state.dart';

/// In-app notifications are a live view of the same reminders as Pengingat.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  int _day(DateTime value) {
    final local = value.toLocal();
    return DateTime.utc(
          local.year,
          local.month,
          local.day,
        ).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
  }

  String _date(DateTime value) {
    const months = [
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
    ];
    final date = value.toLocal();
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _refresh(BuildContext context) async {
    final bloc = context.read<RemindersBloc>();
    final finished = bloc.stream.firstWhere(
      (state) =>
          state.status == RemindersStatus.ready ||
          state.status == RemindersStatus.failure,
    );
    bloc.add(const RemindersRequested());
    await finished;
  }

  @override
  Widget build(BuildContext context) => MoreScaffold(
    title: 'Notifikasi',
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Daftar pengingat',
          onPressed: () => context.push('/more/reminders'),
          icon: const Icon(Icons.event_note_outlined, color: Colors.black),
        ),
        IconButton(
          tooltip: 'Pengaturan notifikasi',
          onPressed: () => context.push('/more/notification-settings'),
          icon: const Icon(Icons.tune_rounded, color: Colors.black),
        ),
      ],
    ),
    child: BlocBuilder<RemindersBloc, RemindersState>(
      builder: (context, state) {
        if ((state.status == RemindersStatus.initial ||
                state.status == RemindersStatus.loading) &&
            state.items.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }
        final today = _day(DateTime.now());
        final groups = <String, List<Reminder>>{
          'Hari ini': [],
          'Mendatang': [],
          'Terlewat': [],
        };
        final sorted = [...state.items]
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
        for (final item in sorted) {
          final day = _day(item.scheduledAt);
          groups[day == today
                  ? 'Hari ini'
                  : day > today
                  ? 'Mendatang'
                  : 'Terlewat']!
              .add(item);
        }
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _refresh(context),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (state.status == RemindersStatus.failure)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: TextButton.icon(
                      onPressed: () => _refresh(context),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Gagal memuat pengingat. Coba lagi'),
                    ),
                  ),
                ),
              if (state.status != RemindersStatus.failure && sorted.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: true,
                  child: AppEmptyState(
                    asset: AppAssets.emptyGeneral,
                    semanticLabel: 'Ilustrasi notifikasi kosong',
                    title: 'Belum Ada Notifikasi',
                    description:
                        'Pengingat kunjungan dan kedaluwarsa akan tampil di sini saat tersedia.',
                  ),
                ),
              if (sorted.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  sliver: SliverList.list(
                    children: [
                      for (final group in groups.entries)
                        if (group.value.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Text(
                                group.key,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${group.value.length}',
                                style: const TextStyle(color: AppColors.muted),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              border: Border.all(color: AppColors.border),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: [
                                for (
                                  var i = 0;
                                  i < group.value.length;
                                  i++
                                ) ...[
                                  if (i > 0)
                                    const Divider(
                                      height: 1,
                                      color: AppColors.border,
                                    ),
                                  _NotificationTile(
                                    item: group.value[i],
                                    date: _date(group.value[i].scheduledAt),
                                    onTap: () => context.push(
                                      '/more/reminders?type=${group.value[i].type == 'visit' ? 'visit' : 'expiry'}',
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class _NotificationTile extends StatelessWidget {
  final Reminder item;
  final String date;
  final VoidCallback onTap;
  const _NotificationTile({
    required this.item,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final visit = item.type == 'visit';
    final color = visit ? AppColors.menuBlue : AppColors.menuGold;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                visit ? Icons.storefront_outlined : Icons.event_busy_outlined,
                color: color,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    visit ? 'Kunjungan toko' : 'Kedaluwarsa produk',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    visit
                        ? item.storeName
                        : '${item.productName ?? 'Produk'} · ${item.storeName}',
                    style: const TextStyle(color: AppColors.muted, height: 1.3),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    date,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
