import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/app_system_ui.dart';
import 'setup_tour.dart';
import '../../../utils/color.dart';
import '../../more/presentation/widgets/more_components.dart';
import '../domain/setup_guide.dart';
import 'setup_guide_bloc.dart';

extension SetupStepCopy on SetupStep {
  String get title => switch (this) {
    SetupStep.workspace => 'Buat profil usaha',
    SetupStep.product => 'Tambah produk pertama',
    SetupStep.store => 'Tambah mitra toko',
    SetupStep.consignment => 'Konfirmasi penitipan pertama',
  };
  String get description => switch (this) {
    SetupStep.workspace =>
      'Isi nama usaha yang akan digunakan untuk mengelola data dan bukti transaksi.',
    SetupStep.product =>
      'Catat nama, stok, dan tanggal produk yang akan dititipkan.',
    SetupStep.store => 'Daftarkan toko yang menerima barang titipan.',
    SetupStep.consignment =>
      'Pilih toko dan produk, lalu konfirmasi jumlah barang yang dititipkan.',
  };
  String get route => switch (this) {
    SetupStep.workspace => '/more/getting-started/workspace',
    SetupStep.product => AppRoutes.productForm,
    SetupStep.store => '/more/stores',
    SetupStep.consignment => AppRoutes.consignmentForm,
  };
  String get instructions => switch (this) {
    SetupStep.workspace =>
      'Masukkan nama usaha, lalu simpan. Nama ini membantu mengenali usaha Anda pada bukti transaksi.',
    SetupStep.product =>
      'Isi nama dan satuan, tanggal produksi serta kedaluwarsa, lalu stok awal. Harga referensi dapat diisi jika tersedia.',
    SetupStep.store =>
      'Buka Tambah Toko, isi data mitra yang diperlukan, lalu simpan. Setelah itu kembali ke panduan ini.',
    SetupStep.consignment =>
      'Pilih mitra dan produk, isi jumlah serta harga titip, lalu pilih Konfirmasi. Draft belum menyelesaikan langkah ini.',
  };
  IconData get icon => switch (this) {
    SetupStep.workspace => Icons.storefront_outlined,
    SetupStep.product => Icons.view_in_ar_outlined,
    SetupStep.store => Icons.store_mall_directory_outlined,
    SetupStep.consignment => Icons.assignment_outlined,
  };
}

class SetupGuidePage extends StatelessWidget {
  const SetupGuidePage({super.key});

  void _open(BuildContext context, SetupStep step) {
    final guide = context.read<SetupGuideBloc>().state.guide;
    if (guide != null) startSetupTour(context, step, guide);
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: AppSystemUi.lightCanvas,
    child: MoreScaffold(
      title: 'Panduan Awal',
      child: BlocBuilder<SetupGuideBloc, SetupGuideState>(
        builder: (context, state) {
          final guide = state.guide;
          if (guide == null) {
            return Center(
              child: state.loading
                  ? const CircularProgressIndicator(color: AppColors.primary)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(state.error ?? 'Panduan belum tersedia.'),
                        TextButton(
                          onPressed: () => context.read<SetupGuideBloc>().add(
                            const SetupGuideRequested(),
                          ),
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
            );
          }
          final count = SetupStep.values.length - guide.remaining;
          final nextStep = SetupStep.values
              .where(
                (step) =>
                    !guide.completed.contains(step) && guide.canStart(step),
              )
              .firstOrNull;
          return RefreshIndicator(
            onRefresh: () async {
              final bloc = context.read<SetupGuideBloc>();
              bloc.add(const SetupGuideRequested());
              await bloc.stream.firstWhere((s) => !s.loading);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF6ED),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        guide.remaining == 0
                            ? 'Persiapan selesai'
                            : 'Siapkan usaha Anda',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF173B25),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Ikuti langkah berikut untuk mulai mencatat penitipan di NIVORA.',
                        style: TextStyle(height: 1.4, color: Color(0xFF486351)),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        '$count dari 4 langkah selesai',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF176532),
                        ),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: count / 4,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(6),
                        backgroundColor: const Color(0xFFD0E6D5),
                        color: AppColors.primary,
                      ),
                      if (nextStep != null) ...[
                        const SizedBox(height: 16),
                        MorePrimaryButton(
                          label: 'Mulai panduan',
                          onPressed: () => _open(context, nextStep),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Langkah persiapan',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                for (final step in SetupStep.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap:
                            guide.completed.contains(step) ||
                                !guide.canStart(step)
                            ? null
                            : () => _open(context, step),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEAF6ED),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  guide.completed.contains(step)
                                      ? Icons.check_rounded
                                      : step.icon,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      step.title,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      step.description,
                                      style: const TextStyle(
                                        height: 1.4,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                    const SizedBox(height: 7),
                                    Text(
                                      guide.completed.contains(step)
                                          ? 'Selesai'
                                          : guide.canStart(step)
                                          ? 'Mulai langkah'
                                          : 'Selesaikan langkah sebelumnya',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            guide.completed.contains(step) ||
                                                guide.canStart(step)
                                            ? AppColors.primary
                                            : AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!guide.completed.contains(step) &&
                                  guide.canStart(step))
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.muted,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (state.error != null)
                  Text(
                    state.error!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class SetupWorkspacePage extends StatefulWidget {
  const SetupWorkspacePage({super.key});
  @override
  State<SetupWorkspacePage> createState() => _SetupWorkspacePageState();
}

class _SetupWorkspacePageState extends State<SetupWorkspacePage> {
  final _name = TextEditingController();
  String? _validation;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<SetupGuideBloc, SetupGuideState>(
    listener: (context, state) {
      if (state.workspaceCreated) context.pop(true);
    },
    builder: (context, state) => MoreScaffold(
      title: 'Buat Profil Usaha',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Nama usaha',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 8),
          SetupTourAnchor(
            id: 'form-workspace',
            child: TextField(
              controller: _name,
              maxLength: 120,
              decoration: InputDecoration(
                hintText: 'Contoh: Usaha Es Cincau',
                errorText: _validation,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Nama ini digunakan pada bukti transaksi. Data usaha lainnya dapat diatur kemudian.',
            style: TextStyle(color: AppColors.muted, height: 1.4),
          ),
          if (state.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                state.error!,
                style: const TextStyle(color: AppColors.danger),
              ),
            ),
          const SizedBox(height: 24),
          SetupTourAnchor(
            id: 'save-workspace',
            child: MorePrimaryButton(
              label: state.saving ? 'Menyimpan…' : 'Simpan Usaha',
              onPressed: state.saving
                  ? null
                  : () {
                      final name = _name.text.trim();
                      if (name.isEmpty) {
                        setState(() => _validation = 'Nama usaha wajib diisi.');
                        return;
                      }
                      setState(() => _validation = null);
                      context.read<SetupGuideBloc>().add(
                        SetupWorkspaceSubmitted(name),
                      );
                    },
            ),
          ),
        ],
      ),
    ),
  );
}
