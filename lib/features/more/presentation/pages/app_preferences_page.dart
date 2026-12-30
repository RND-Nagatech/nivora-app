import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../utils/injector.dart';
import '../../../notifications/data/push_service.dart';
import '../../../notifications/presentation/push_settings_bloc.dart';
import '../../../notifications/presentation/push_settings_event.dart';
import '../../../notifications/presentation/push_settings_state.dart';
import 'package:go_router/go_router.dart';
import '../../../../utils/color.dart';
import '../widgets/more_components.dart';

class NotificationSettingsPage extends StatelessWidget {
  const NotificationSettingsPage({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        PushSettingsBloc(getIt<PushService>())..add(const PushSettingsLoaded()),
    child: MoreScaffold(
      title: 'Notifikasi',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Pengingat Usaha',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Lihat jadwal kunjungan dan produk yang mendekati kedaluwarsa dari data usaha.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 18),
          MoreMenuGroup(
            children: [
              MoreMenuTile(
                icon: Icons.event_note_outlined,
                title: 'Daftar Pengingat',
                subtitle: 'Kunjungan dan kedaluwarsa',
                onTap: () => context.push('/more/reminders'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          BlocBuilder<PushSettingsBloc, PushSettingsState>(
            builder: (context, state) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Notifikasi perangkat'),
                  subtitle: Text(
                    state.available
                        ? 'Izinkan notifikasi push di perangkat ini.'
                        : 'Firebase belum dikonfigurasi untuk aplikasi ini.',
                  ),
                  value: state.enabled && state.available,
                  onChanged: state.busy || !state.available
                      ? null
                      : (value) => context.read<PushSettingsBloc>().add(
                          PushSettingsChanged(value),
                        ),
                ),
                if (state.error != null)
                  Text(state.error!, style: const TextStyle(color: Colors.red)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class LanguageSettingsPage extends StatelessWidget {
  const LanguageSettingsPage({super.key});
  @override
  Widget build(BuildContext context) => MoreScaffold(
    title: 'Bahasa',
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: const [
        Text(
          'Bahasa Aplikasi',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 16),
        MoreMenuGroup(
          children: [
            MoreMenuTile(
              icon: Icons.language_outlined,
              title: 'Bahasa Indonesia',
              subtitle: 'Bahasa yang tersedia saat ini',
              trailing: Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
