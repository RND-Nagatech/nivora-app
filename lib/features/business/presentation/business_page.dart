import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../utils/color.dart';
import '../../more/presentation/widgets/more_components.dart';
import '../../subscriptions/data/subscription_feature_access.dart';
import '../domain/business_profile.dart';
import 'business_bloc.dart';

class BusinessPage extends StatefulWidget {
  final BusinessRepository repository;
  final SubscriptionFeatureAccess access;
  const BusinessPage({
    super.key,
    required this.repository,
    required this.access,
  });
  @override
  State<BusinessPage> createState() => _BusinessPageState();
}

class _BusinessPageState extends State<BusinessPage> {
  final name = TextEditingController();
  final type = TextEditingController();
  final address = TextEditingController();
  bool filled = false;
  String? validationError;
  Uint8List? logo;
  String? logoName;
  bool removeLogo = false;

  @override
  void dispose() {
    name.dispose();
    type.dispose();
    address.dispose();
    super.dispose();
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickLogo() async {
    try {
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (selected == null) return;
      final extension = selected.name.toLowerCase().split('.').last;
      if (!['jpg', 'jpeg', 'png'].contains(extension) ||
          await selected.length() > 5 * 1024 * 1024) {
        _notice('Pilih logo JPG/PNG maksimal 5 MB.');
        return;
      }
      final bytes = await selected.readAsBytes();
      if (bytes.isEmpty) {
        _notice('Logo tidak dapat dibaca.');
        return;
      }
      if (!mounted) return;
      setState(() {
        logo = bytes;
        logoName = selected.name;
        removeLogo = false;
      });
      context.read<BusinessBloc>().add(
        BusinessLogoUploaded(bytes, selected.name),
      );
    } catch (_) {
      _notice('Logo belum dapat dipilih. Coba lagi.');
    }
  }

  void _removeLogo() {
    if (removeLogo && logo == null) return;
    setState(() {
      logo = null;
      logoName = null;
      removeLogo = true;
    });
    context.read<BusinessBloc>().add(const BusinessLogoRemoved());
  }

  Widget _logoPreview(BusinessState state) {
    Widget fallback = Container(
      color: const Color(0xFFF2F3EF),
      child: const Icon(
        Icons.storefront_outlined,
        color: AppColors.primary,
        size: 36,
      ),
    );
    Widget content = logo != null
        ? Image.memory(logo!, fit: BoxFit.cover)
        : !removeLogo && state.profile?.logoImage != null
        ? FutureBuilder<Uint8List?>(
            future: widget.repository.logo(),
            builder: (context, snapshot) => snapshot.hasData
                ? Image.memory(snapshot.data!, fit: BoxFit.cover)
                : fallback,
          )
        : fallback;
    return Container(
      width: 88,
      height: 88,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD7DADD)),
      ),
      child: content,
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<BusinessBloc, BusinessState>(
    listener: (context, state) {
      if (!filled && state.profile != null) {
        name.text = state.profile!.name;
        type.text = state.profile!.type;
        address.text = state.profile!.address;
        filled = true;
      }
      if (state.status == BusinessStatus.saved) {
        context.go('/home');
      }
    },
    builder: (context, state) => MoreScaffold(
      title: 'Profil Usaha',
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.storefront_outlined,
                      color: AppColors.primary,
                      size: 46,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.error ??
                          'Siapkan nama usaha saat menambahkan produk pertama.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    MorePrimaryButton(
                      label: 'Coba lagi',
                      onPressed: () => context.read<BusinessBloc>().add(
                        const BusinessRequested(),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                FutureBuilder<bool>(
                  future: widget.access.can('workspaceLogo'),
                  builder: (context, snapshot) {
                    if (snapshot.data != true) {
                      return const SizedBox.shrink();
                    }
                    return Column(
                      children: [
                        Center(child: _logoPreview(state)),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextButton.icon(
                              onPressed: state.logoBusy ? null : _pickLogo,
                              icon: const Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 20,
                              ),
                              label: Text(
                                state.logoBusy ? 'Menyimpan…' : 'Pilih Logo',
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (logo != null ||
                                (!removeLogo &&
                                    state.profile?.logoImage != null))
                              TextButton.icon(
                                onPressed: state.logoBusy ? null : _removeLogo,
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                ),
                                label: const Text('Hapus'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Logo tampil pada struk dan laporan PDF.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                    );
                  },
                ),
                const Text(
                  'Data Usaha',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                MoreTextField(
                  controller: name,
                  label: 'Nama Usaha',
                  hint: 'Contoh: Dapur Berkah',
                  icon: Icons.storefront_outlined,
                ),
                const SizedBox(height: 18),
                MoreTextField(
                  controller: type,
                  label: 'Jenis Usaha (Opsional)',
                  hint: 'Contoh: Makanan dan minuman',
                  icon: Icons.category_outlined,
                ),
                const SizedBox(height: 18),
                MoreTextField(
                  controller: address,
                  label: 'Alamat Usaha (Opsional)',
                  hint: 'Contoh: Jl. Melati No. 10, Bandung',
                  icon: Icons.location_on_outlined,
                  maxLines: 3,
                ),
                if (validationError != null || state.error != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    validationError ?? state.error!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ],
                const SizedBox(height: 22),
                MorePrimaryButton(
                  label: state.status == BusinessStatus.saving
                      ? 'Menyimpan…'
                      : 'Simpan Perubahan',
                  onPressed: state.status == BusinessStatus.saving
                      ? null
                      : () {
                          final trimmed = name.text.trim();
                          if (trimmed.isEmpty ||
                              trimmed.length > 120 ||
                              type.text.length > 80 ||
                              address.text.length > 500) {
                            setState(
                              () => validationError =
                                  'Periksa panjang isian. Nama usaha wajib diisi.',
                            );
                            return;
                          }
                          setState(() => validationError = null);
                          context.read<BusinessBloc>().add(
                            BusinessSaved(
                              trimmed,
                              type.text.trim(),
                              address.text.trim(),
                            ),
                          );
                        },
                ),
                const SizedBox(height: 18),
                MorePrimaryButton(
                  label: 'Kelola Mitra Toko',
                  icon: Icons.storefront_outlined,
                  onPressed: () => context.push('/more/stores'),
                ),
              ],
            ),
    ),
  );
}
