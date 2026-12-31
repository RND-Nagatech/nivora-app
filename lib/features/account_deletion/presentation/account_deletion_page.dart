import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_system_ui.dart';
import '../../../utils/color.dart';
import '../../login/presentation/bloc/login_bloc.dart';
import '../../login/presentation/bloc/login_event.dart';
import '../../more/presentation/widgets/more_components.dart';
import 'account_deletion_bloc.dart';

class AccountDeletionPage extends StatefulWidget {
  const AccountDeletionPage({super.key});
  @override
  State<AccountDeletionPage> createState() => _AccountDeletionPageState();
}

class _AccountDeletionPageState extends State<AccountDeletionPage> {
  final password = TextEditingController();
  bool confirmed = false;
  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(BuildContext context) => showAppDialog<void>(
    context: context,
    dismissible: true,
    builder: (dialogContext) => AppDialog(
      icon: Icons.delete_forever_outlined,
      title: 'Hapus Akun Permanen?',
      message:
          'Semua data akun akan dihapus permanen dan tidak dapat dipulihkan: data usaha, produk beserta fotonya, foto toko, logo usaha, catatan penitipan, penjualan, penarikan, pembayaran, pengingat, dan laporan. Akses login di semua perangkat juga akan dicabut.',
      actions: [
        AppDialogAction(
          label: 'Batal',
          onPressed: () => Navigator.of(dialogContext).pop(),
        ),
        AppDialogAction(
          label: 'Ya, Hapus Permanen',
          destructive: true,
          onPressed: () {
            Navigator.of(dialogContext).pop();
            context.read<AccountDeletionBloc>().add(
              AccountDeletionSubmitted(password.text),
            );
          },
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: AppSystemUi.lightCanvas,
    child: BlocConsumer<AccountDeletionBloc, AccountDeletionState>(
      listener: (context, state) {
        if (state.status == AccountDeletionStatus.success) {
          context.read<LoginBloc>().add(const LoginAccountDeleted());
        }
      },
      builder: (context, state) => MoreScaffold(
        title: 'Hapus Akun',
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(
              Icons.delete_forever_outlined,
              color: AppColors.danger,
              size: 52,
            ),
            const SizedBox(height: 16),
            const Text(
              'Hapus akun dan data usaha',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Text(
              'Akun, sesi login, dan seluruh data usaha — termasuk produk beserta fotonya, foto toko, dan logo usaha — akan dihapus. Tindakan ini tidak dapat dibatalkan. Masukkan password untuk melanjutkan.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            MoreTextField(
              controller: password,
              label: 'Password Akun',
              hint: 'Masukkan password untuk konfirmasi',
              icon: Icons.lock_outline,
              obscureText: true,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () => setState(() => confirmed = !confirmed),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 25,
                      height: 25,
                      decoration: BoxDecoration(
                        color: confirmed ? AppColors.danger : Colors.white,
                        border: Border.all(
                          color: confirmed
                              ? AppColors.danger
                              : AppColors.border,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: confirmed
                          ? const Icon(
                              Icons.check,
                              size: 19,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Saya memahami akun dan data usaha akan dihapus permanen.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (state.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  state.error!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            const SizedBox(height: 20),
            MoreDestructiveButton(
              label: state.status == AccountDeletionStatus.submitting
                  ? 'Menghapus…'
                  : 'Hapus Akun Permanen',
              onPressed:
                  !confirmed ||
                      password.text.isEmpty ||
                      state.status == AccountDeletionStatus.submitting
                  ? null
                  : () => _confirmDelete(context),
            ),
          ],
        ),
      ),
    ),
  );
}
