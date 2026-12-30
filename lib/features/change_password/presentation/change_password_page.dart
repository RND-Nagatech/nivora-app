import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../utils/color.dart';
import '../../login/presentation/bloc/login_bloc.dart';
import '../../login/presentation/bloc/login_event.dart';
import '../../more/presentation/widgets/more_components.dart';
import 'change_password_bloc.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});
  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final current = TextEditingController();
  final next = TextEditingController();
  final confirmation = TextEditingController();
  String? validationError;
  @override
  void dispose() {
    current.dispose();
    next.dispose();
    confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<ChangePasswordBloc, ChangePasswordState>(
    listener: (context, state) {
      if (state.status == ChangePasswordStatus.success) {
        context.read<LoginBloc>().add(const LoginCredentialsChanged());
      }
    },
    builder: (context, state) => MoreScaffold(
      title: 'Ubah Password',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Amankan akunmu',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Setelah password berubah, semua perangkat akan keluar. Masuk kembali dengan password baru.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 24),
          MoreTextField(
            controller: current,
            label: 'Password Saat Ini',
            hint: 'Masukkan password saat ini',
            icon: Icons.lock_outline,
            obscureText: true,
          ),
          const SizedBox(height: 18),
          MoreTextField(
            controller: next,
            label: 'Password Baru',
            hint: 'Buat password baru, minimal 12 karakter',
            icon: Icons.lock_reset_outlined,
            obscureText: true,
          ),
          const SizedBox(height: 18),
          MoreTextField(
            controller: confirmation,
            label: 'Konfirmasi Password Baru',
            hint: 'Ulangi password baru',
            icon: Icons.lock_outline,
            obscureText: true,
          ),
          if (validationError != null || state.error != null) ...[
            const SizedBox(height: 14),
            Text(
              validationError ?? state.error!,
              style: const TextStyle(color: AppColors.danger),
            ),
          ],
          const SizedBox(height: 24),
          MorePrimaryButton(
            label: state.status == ChangePasswordStatus.submitting
                ? 'Menyimpan…'
                : 'Simpan Password',
            onPressed: state.status == ChangePasswordStatus.submitting
                ? null
                : () {
                    if (current.text.isEmpty ||
                        next.text.length < 12 ||
                        next.text.length > 128 ||
                        next.text != confirmation.text) {
                      setState(
                        () => validationError =
                            'Periksa password dan konfirmasinya. Password baru minimal 12 karakter.',
                      );
                      return;
                    }
                    setState(() => validationError = null);
                    context.read<ChangePasswordBloc>().add(
                      ChangePasswordSubmitted(
                        current.text,
                        next.text,
                        confirmation.text,
                      ),
                    );
                  },
          ),
        ],
      ),
    ),
  );
}
