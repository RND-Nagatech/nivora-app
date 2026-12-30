import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../../utils/color.dart';
import '../bloc/system_health_bloc.dart';
import '../bloc/system_health_event.dart';
import '../bloc/system_health_state.dart';

class FoundationPage extends StatelessWidget {
  const FoundationPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'NIVORA',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 44),
              Text(
                'Kelola titipan,\nlebih tertata.',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 16),
              Text(
                'Ruang untuk mengelola produk, penitipan, dan perkembangan usaha Anda.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 32),
              BlocBuilder<SystemHealthBloc, SystemHealthState>(
                builder: (context, state) {
                  final busy = state.status == SystemHealthStatus.loading;
                  final ready = state.status == SystemHealthStatus.ready;
                  final title = switch (state.status) {
                    SystemHealthStatus.initial => 'Periksa koneksi layanan',
                    SystemHealthStatus.loading => 'Memeriksa layanan',
                    SystemHealthStatus.ready => 'Layanan terhubung',
                    SystemHealthStatus.failure => 'Koneksi belum tersedia',
                  };
                  return AppSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          ready
                              ? Icons.check_circle_outline_rounded
                              : Icons.hub_outlined,
                          color: AppColors.primary,
                          size: 32,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          state.message ??
                              (ready
                                  ? 'API dan database siap menerima permintaan.'
                                  : 'Pastikan layanan dapat dijangkau sebelum melanjutkan.'),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (kDebugMode &&
                            (state.failureCode == 'API_NOT_CONFIGURED' ||
                                state.failureCode == 'API_CONFIG_INVALID')) ...[
                          const SizedBox(height: 12),
                          const Text(
                            'Development: atur API_BASE_URL melalui --dart-define, lalu jalankan ulang aplikasi.',
                          ),
                        ],
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: busy
                                ? null
                                : () => context.read<SystemHealthBloc>().add(
                                    const SystemHealthCheckRequested(),
                                  ),
                            child: busy
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    state.status == SystemHealthStatus.failure
                                        ? 'Coba lagi'
                                        : 'Periksa koneksi',
                                  ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),
              const Text(
                'Versi pengembangan • Fondasi aplikasi\nFitur operasional akan ditambahkan bertahap.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
