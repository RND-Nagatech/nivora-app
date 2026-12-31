import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../setup_guide/presentation/setup_tour.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_scroll_aware_header.dart';
import '../../../shared/widgets/app_system_ui.dart';
import '../../../utils/color.dart';
import '../../../utils/app_assets.dart';
import '../../../utils/media_limits.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../more/presentation/widgets/more_components.dart';
import '../domain/store.dart';
import 'stores_bloc.dart';

class StoresPage extends StatefulWidget {
  const StoresPage({super.key});
  @override
  State<StoresPage> createState() => _StoresPageState();
}

class _StoresPageState extends State<StoresPage> {
  final search = TextEditingController();
  final _scrollController = ScrollController();
  Timer? debounce;
  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _search(String value) {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        context.read<StoresBloc>().add(StoresRequested(value.trim()));
      }
    });
  }

  void openForm([Store? store]) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider.value(
        value: context.read<StoresBloc>(),
        child: StoreFormPage(store: store),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: AppSystemUi.lightCanvas,
    child: Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            AppScrollAwareHeader(
              controller: _scrollController,
              child: ColoredBox(
                color: Colors.white,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 23,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Mitra Toko',
                              style: appHeaderTitleStyle,
                            ),
                          ),
                          Tooltip(
                            message: 'Tambah toko',
                            child: InkWell(
                              onTap: () => openForm(),
                              borderRadius: BorderRadius.circular(30),
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(
                                        alpha: .18,
                                      ),
                                      blurRadius: 12,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.add,
                                  color: Colors.white,
                                  size: 32,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
                      child: TextField(
                        controller: search,
                        maxLength: 100,
                        onChanged: _search,
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: 'Cari nama toko...',
                          prefixIcon: const Icon(Icons.search, size: 28),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 16,
                            horizontal: 16,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: const BorderSide(
                              color: Color(0xFFE2E3E5),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: const BorderSide(
                              color: Color(0xFFE2E3E5),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: BlocBuilder<StoresBloc, StoresState>(
                builder: (context, state) {
                  if ((state.status == StoresStatus.initial ||
                          state.status == StoresStatus.loading) &&
                      state.items.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state.status == StoresStatus.failure &&
                      state.items.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(state.error ?? 'Toko belum dapat dimuat.'),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: 220,
                            child: MorePrimaryButton(
                              label: 'Coba Lagi',
                              onPressed: () => context.read<StoresBloc>().add(
                                StoresRequested(search.text),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  if (state.items.isEmpty) {
                    final searching = search.text.isNotEmpty;
                    return AppEmptyState(
                      asset: AppAssets.emptyGeneral,
                      title: searching
                          ? 'Toko tidak ditemukan'
                          : 'Belum Ada Mitra Toko',
                      description: searching
                          ? 'Coba kata kunci lain untuk menemukan mitra toko.'
                          : 'Tambahkan mitra toko untuk mulai mencatat penitipan.',
                      semanticLabel: 'Ilustrasi data toko kosong',
                      action: searching
                          ? null
                          : SizedBox(
                              width: 230,
                              child: MorePrimaryButton(
                                label: 'Tambah Toko',
                                icon: Icons.add,
                                onPressed: () => openForm(),
                              ),
                            ),
                    );
                  }
                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    itemCount: state.items.length,
                    itemBuilder: (context, index) {
                      final store = state.items[index];
                      final address = store.addressText?.trim();
                      final phone = store.phone?.trim();
                      final picName = store.picName?.trim();
                      return Column(
                        children: [
                          InkWell(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => BlocProvider.value(
                                  value: context.read<StoresBloc>(),
                                  child: StoreDetailPage(store: store),
                                ),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                children: [
                                  if (store.hasPhoto)
                                    _StorePhoto(
                                      key: ValueKey(
                                        '${store.id}:${store.photoVersion}',
                                      ),
                                      store: store,
                                      repository: context
                                          .read<StoresBloc>()
                                          .repository,
                                      size: 52,
                                    )
                                  else
                                    const _StorePlaceholder(size: 52),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          store.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        if (address?.isNotEmpty == true) ...[
                                          const SizedBox(height: 5),
                                          _StoreInfoLine(
                                            icon: Icons.place_outlined,
                                            text: address!,
                                          ),
                                        ],
                                        if (phone?.isNotEmpty == true ||
                                            picName?.isNotEmpty == true) ...[
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              if (phone?.isNotEmpty == true)
                                                Flexible(
                                                  flex: 3,
                                                  fit: FlexFit.loose,
                                                  child: _StoreInfoLine(
                                                    icon: Icons.phone_outlined,
                                                    text: phone!,
                                                  ),
                                                ),
                                              if (phone?.isNotEmpty == true &&
                                                  picName?.isNotEmpty == true)
                                                const SizedBox(width: 8),
                                              if (picName?.isNotEmpty == true)
                                                Flexible(
                                                  flex: 2,
                                                  fit: FlexFit.loose,
                                                  child: _StoreInfoLine(
                                                    icon: Icons.person_outline,
                                                    text: picName!,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 22,
                                    color: AppColors.muted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(height: 1, color: Color(0xFFE7E8E9)),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _StorePhoto extends StatefulWidget {
  final Store store;
  final StoresRepository repository;
  final double size;
  const _StorePhoto({
    super.key,
    required this.store,
    required this.repository,
    required this.size,
  });

  @override
  State<_StorePhoto> createState() => _StorePhotoState();
}

class _StorePhotoState extends State<_StorePhoto> {
  late final Future<Uint8List>? photo = widget.store.hasPhoto
      ? widget.repository.photo(widget.store.id)
      : null;

  Widget get fallback => _StorePlaceholder(size: widget.size);

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(13),
    child: SizedBox(
      width: widget.size,
      height: widget.size,
      child: photo == null
          ? fallback
          : FutureBuilder<Uint8List>(
              future: photo,
              builder: (context, snapshot) => snapshot.hasData
                  ? Image.memory(
                      snapshot.data!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => fallback,
                    )
                  : fallback,
            ),
    ),
  );
}

class _StorePlaceholder extends StatelessWidget {
  final double size;

  const _StorePlaceholder({required this.size});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: const Color(0xFFF2F3EF),
      borderRadius: BorderRadius.circular(13),
    ),
    child: const Icon(Icons.store_rounded, color: Color(0xFF727A72), size: 29),
  );
}

class _StoreInfoLine extends StatelessWidget {
  final IconData icon;
  final String text;

  const _StoreInfoLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: AppColors.muted),
      const SizedBox(width: 5),
      Flexible(
        fit: FlexFit.loose,
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
        ),
      ),
    ],
  );
}

class StoreFormPage extends StatefulWidget {
  final Store? store;
  const StoreFormPage({super.key, this.store});
  @override
  State<StoreFormPage> createState() => _StoreFormPageState();
}

class _StoreFormPageState extends State<StoreFormPage> {
  late final int initialSaved;
  Uint8List? photo;
  String? photoName;
  bool removePhoto = false;

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickPhoto() async {
    try {
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (selected == null) return;
      final extension = selected.name.toLowerCase().split('.').last;
      if (!['jpg', 'jpeg', 'png'].contains(extension) ||
          await selected.length() > maxMediaBytes(kDefaultMaxMediaMb)) {
        _notice('Pilih foto JPG/PNG maksimal $kDefaultMaxMediaMb MB.');
        return;
      }
      final bytes = await selected.readAsBytes();
      if (bytes.isEmpty) {
        _notice('Foto tidak dapat dibaca.');
        return;
      }
      if (!mounted) return;
      setState(() {
        photo = bytes;
        photoName = selected.name;
        removePhoto = false;
      });
    } catch (_) {
      _notice('Foto belum dapat dipilih. Coba lagi.');
    }
  }

  late final fields = <String, TextEditingController>{
    'name': TextEditingController(text: widget.store?.name),
    'picName': TextEditingController(text: widget.store?.picName),
    'phone': TextEditingController(text: widget.store?.phone),
    'addressText': TextEditingController(text: widget.store?.addressText),
    'mapsUrl': TextEditingController(text: widget.store?.mapsUrl),
    'notes': TextEditingController(text: widget.store?.notes),
  };
  @override
  void initState() {
    super.initState();
    initialSaved = context.read<StoresBloc>().state.saved;
  }

  @override
  void dispose() {
    for (final controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocListener<StoresBloc, StoresState>(
    listenWhen: (a, b) =>
        a.saved != b.saved || (a.error != b.error && b.error != null),
    listener: (context, state) {
      if (state.saved > initialSaved && state.status == StoresStatus.ready) {
        if (state.photoFailed) {
          _notice(
            'Data toko tersimpan, tetapi perubahan foto gagal. Buka toko untuk mencoba lagi.',
          );
        }
        Navigator.pop(context, state.savedStore);
      } else if (state.error != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(state.error!)));
      }
    },
    child: MoreScaffold(
      title: widget.store == null ? 'Tambah Mitra Toko' : 'Ubah Data Toko',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                if (photo != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.memory(
                      photo!,
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                    ),
                  )
                else if (widget.store != null && !removePhoto)
                  _StorePhoto(
                    key: ValueKey(
                      '${widget.store!.id}:${widget.store!.photoVersion}',
                    ),
                    store: widget.store!,
                    repository: context.read<StoresBloc>().repository,
                    size: 96,
                  )
                else
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9F8EA),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.add_photo_alternate_outlined,
                      color: AppColors.primary,
                      size: 36,
                    ),
                  ),
                const SizedBox(height: 10),
                const Text(
                  'Foto Toko (Opsional)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  'JPG atau PNG, maksimal $kDefaultMaxMediaMb MB',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                TextButton(
                  onPressed: _pickPhoto,
                  child: Text(
                    photo != null ||
                            (widget.store?.hasPhoto == true && !removePhoto)
                        ? 'Ganti Foto'
                        : 'Pilih Foto',
                  ),
                ),
                if (photo != null ||
                    (widget.store?.hasPhoto == true && !removePhoto))
                  TextButton(
                    onPressed: () => setState(() {
                      photo = null;
                      photoName = null;
                      removePhoto = widget.store?.hasPhoto == true;
                    }),
                    child: const Text('Hapus Foto'),
                  ),
                if (removePhoto)
                  TextButton(
                    onPressed: () => setState(() => removePhoto = false),
                    child: const Text('Batalkan Hapus'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          for (final field in [
            ('name', 'Nama Toko *', 'Contoh: Toko Berkah'),
            ('picName', 'Kontak PIC (Opsional)', 'Contoh: Budi Santoso'),
            ('phone', 'Nomor Telepon (Opsional)', 'Contoh: 081234567890'),
            (
              'addressText',
              'Alamat (Opsional)',
              'Contoh: Jl. Melati No. 10, Bandung',
            ),
            (
              'mapsUrl',
              'Link Google Maps (Opsional)',
              'Tempel tautan Google Maps',
            ),
            (
              'notes',
              'Catatan (Opsional)',
              'Contoh: Buka setiap hari pukul 08.00–20.00',
            ),
          ]) ...[
            SetupTourAnchor(
              id: field.$1 == 'name' ? 'form-store' : 'store-field-${field.$1}',
              child: MoreTextField(
                controller: fields[field.$1]!,
                label: field.$2,
                hint: field.$3,
                maxLines: field.$1 == 'notes' ? 3 : 1,
              ),
            ),
            const SizedBox(height: 14),
          ],
          BlocBuilder<StoresBloc, StoresState>(
            builder: (context, state) => SetupTourAnchor(
              id: 'save-store',
              child: MorePrimaryButton(
                label: state.status == StoresStatus.saving
                    ? 'Menyimpan…'
                    : 'Simpan Toko',
                onPressed: state.status == StoresStatus.saving
                    ? null
                    : () {
                        if (fields['name']!.text.trim().isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Nama toko wajib diisi.'),
                            ),
                          );
                          return;
                        }
                        context.read<StoresBloc>().add(
                          StoreSaved(
                            widget.store,
                            {
                              for (final entry in fields.entries)
                                entry.key: entry.value.text.trim(),
                            },
                            photo: photo,
                            photoName: photoName,
                            removePhoto: removePhoto,
                          ),
                        );
                      },
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class StoreDetailPage extends StatelessWidget {
  final Store store;
  const StoreDetailPage({super.key, required this.store});
  Future<void> _archive(BuildContext context) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: 'Arsipkan toko?',
        icon: null,
        message:
            'Toko tidak akan muncul pada pilihan penitipan baru. Riwayat tetap tersimpan.',
        actions: [
          AppDialogAction(
            label: 'Batal',
            onPressed: () => Navigator.pop(dialogContext, false),
          ),
          AppDialogAction(
            label: 'Arsipkan',
            destructive: true,
            onPressed: () => Navigator.pop(dialogContext, true),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<StoresBloc>().add(StoreArchived(store.id));
    }
  }

  @override
  Widget build(BuildContext context) => BlocListener<StoresBloc, StoresState>(
    listenWhen: (a, b) =>
        a.saved != b.saved || (a.error != b.error && b.error != null),
    listener: (context, state) {
      if (state.status == StoresStatus.ready &&
          state.items.every((item) => item.id != store.id)) {
        Navigator.pop(context);
      } else if (state.error != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(state.error!)));
      }
    },
    child: BlocBuilder<StoresBloc, StoresState>(
      builder: (context, state) {
        final current = state.items.where((item) => item.id == store.id);
        final shown = current.isEmpty ? store : current.first;
        return MoreScaffold(
          title: 'Detail Toko',
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _StoreHeaderCard(store: shown),
              const SizedBox(height: 22),
              const _StoreSectionLabel('Informasi Toko'),
              MoreMenuGroup(
                children: [
                  _detail(
                    Icons.person_outline,
                    'Kontak PIC',
                    shown.picName,
                    AppColors.menuPurple,
                  ),
                  _detail(
                    Icons.phone_outlined,
                    'Nomor Telepon',
                    shown.phone,
                    AppColors.menuBlue,
                  ),
                  _detail(
                    Icons.place_outlined,
                    'Alamat',
                    shown.addressText,
                    AppColors.menuGreen,
                  ),
                  _detail(
                    Icons.notes_outlined,
                    'Catatan',
                    shown.notes,
                    AppColors.menuGold,
                  ),
                ],
              ),
              if (shown.addressText != null || shown.mapsUrl != null) ...[
                const SizedBox(height: 20),
                const _StoreSectionLabel('Lokasi'),
                MoreMenuGroup(
                  children: [
                    if (shown.addressText != null)
                      MoreMenuTile(
                        icon: Icons.copy_outlined,
                        title: 'Salin Alamat',
                        color: AppColors.menuBlue,
                        onTap: () => Clipboard.setData(
                          ClipboardData(text: shown.addressText!),
                        ),
                      ),
                    if (shown.mapsUrl != null)
                      MoreMenuTile(
                        icon: Icons.map_outlined,
                        title: 'Buka di Google Maps',
                        color: AppColors.menuGreen,
                        onTap: () => launchUrl(
                          Uri.parse(shown.mapsUrl!),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              const _StoreSectionLabel('Kelola Toko'),
              MorePrimaryButton(
                label: 'Ubah Data Toko',
                icon: Icons.edit_outlined,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => BlocProvider.value(
                      value: context.read<StoresBloc>(),
                      child: StoreFormPage(store: shown),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              MoreMenuGroup(
                children: [
                  MoreMenuTile(
                    icon: Icons.delete_outline,
                    title: 'Arsipkan Toko',
                    color: AppColors.danger,
                    onTap: () => _archive(context),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
  Widget _detail(IconData icon, String label, String? value, Color color) =>
      MoreMenuTile(
        icon: icon,
        color: color,
        title: label,
        subtitle: value?.isNotEmpty == true ? value! : 'Belum diisi',
        trailing: const SizedBox.shrink(),
      );
}

class _StoreSectionLabel extends StatelessWidget {
  final String title;
  const _StoreSectionLabel(this.title);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
      ),
    ),
  );
}

class _StoreHeaderCard extends StatelessWidget {
  final Store store;
  const _StoreHeaderCard({required this.store});

  @override
  Widget build(BuildContext context) {
    final active = store.status == 'active';
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x260B713C),
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF064831), Color(0xFF08763D), Color(0xFF0B9842)],
            ),
          ),
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _StoreCardPattern()),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 3,
                          height: 14,
                          color: const Color(0xFF9FF0B2),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'MITRA TOKO',
                            style: TextStyle(
                              color: Color(0xFFE0F7E7),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .32),
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: active
                                      ? const Color(0xFFAEF5B7)
                                      : Colors.white70,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                active ? 'Aktif' : 'Diarsipkan',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .2),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .25),
                            ),
                          ),
                          child: _StorePhoto(
                            key: ValueKey('${store.id}:${store.photoVersion}'),
                            store: store,
                            repository: context.read<StoresBloc>().repository,
                            size: 52,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            store.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoreCardPattern extends CustomPainter {
  const _StoreCardPattern();

  @override
  void paint(Canvas canvas, Size size) {
    final band = Path()
      ..moveTo(size.width * .79, 0)
      ..lineTo(size.width * .97, 0)
      ..lineTo(size.width * .59, size.height)
      ..lineTo(size.width * .41, size.height)
      ..close();
    canvas.drawPath(band, Paint()..color = const Color(0x13FFFFFF));
    final narrowBand = Path()
      ..moveTo(size.width * .98, 0)
      ..lineTo(size.width * 1.04, 0)
      ..lineTo(size.width * .66, size.height)
      ..lineTo(size.width * .60, size.height)
      ..close();
    canvas.drawPath(narrowBand, Paint()..color = const Color(0x1BFFFFFF));
  }

  @override
  bool shouldRepaint(covariant _StoreCardPattern oldDelegate) => false;
}
