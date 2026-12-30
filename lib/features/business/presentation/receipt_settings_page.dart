import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../utils/color.dart';
import '../../more/presentation/widgets/more_components.dart';
import 'business_bloc.dart';

class ReceiptSettingsPage extends StatefulWidget {
  const ReceiptSettingsPage({super.key});
  @override
  State<ReceiptSettingsPage> createState() => _ReceiptSettingsPageState();
}

class _ReceiptSettingsPageState extends State<ReceiptSettingsPage> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  final footer = TextEditingController();
  bool filled = false;
  String? validationError;
  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    address.dispose();
    footer.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<BusinessBloc, BusinessState>(
    listener: (context, state) {
      if (!filled && state.profile != null) {
        name.text = state.profile!.receiptName;
        phone.text = state.profile!.receiptPhone;
        address.text = state.profile!.receiptAddress;
        footer.text = state.profile!.receiptFooter;
        filled = true;
      }
      if (state.status == BusinessStatus.saved) context.go('/home');
    },
    builder: (context, state) => MoreScaffold(
      title: 'Pengaturan Struk',
      child:
          state.status == BusinessStatus.loading ||
              state.status == BusinessStatus.initial
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : state.profile == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  state.error ?? 'Siapkan usaha terlebih dahulu.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Identitas di struk',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Perubahan akan muncul pada pratinjau dan PDF struk yang dibuka setelah disimpan.',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 22),
                MoreTextField(
                  controller: name,
                  label: 'Nama pada Struk',
                  hint: 'Contoh: Dapur Berkah',
                  icon: Icons.storefront_outlined,
                ),
                const SizedBox(height: 18),
                MoreTextField(
                  controller: phone,
                  label: 'Nomor Kontak (Opsional)',
                  hint: 'Contoh: 081234567890',
                  icon: Icons.phone_outlined,
                ),
                const SizedBox(height: 18),
                MoreTextField(
                  controller: address,
                  label: 'Alamat (Opsional)',
                  hint: 'Contoh: Jl. Melati No. 10, Bandung',
                  icon: Icons.location_on_outlined,
                  maxLines: 3,
                ),
                const SizedBox(height: 18),
                MoreTextField(
                  controller: footer,
                  label: 'Catatan Kaki (Opsional)',
                  hint: 'Contoh: Terima kasih telah bekerja sama',
                  icon: Icons.notes_outlined,
                  maxLines: 3,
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
                  label: state.status == BusinessStatus.saving
                      ? 'Menyimpan…'
                      : 'Simpan Pengaturan',
                  onPressed: state.status == BusinessStatus.saving
                      ? null
                      : () {
                          if (name.text.trim().isEmpty ||
                              name.text.length > 120 ||
                              phone.text.length > 32 ||
                              address.text.length > 500 ||
                              footer.text.length > 200) {
                            setState(
                              () => validationError =
                                  'Periksa panjang isian. Nama struk wajib diisi.',
                            );
                            return;
                          }
                          setState(() => validationError = null);
                          context.read<BusinessBloc>().add(
                            ReceiptProfileSaved(
                              name.text.trim(),
                              phone.text.trim(),
                              address.text.trim(),
                              footer.text.trim(),
                            ),
                          );
                        },
                ),
              ],
            ),
    ),
  );
}
