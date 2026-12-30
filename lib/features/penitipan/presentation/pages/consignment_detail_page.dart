import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../routing/app_routes.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_scroll_aware_header.dart';
import '../../../../utils/color.dart';
import '../../../stores/domain/store.dart';
import '../../domain/entities/consignment.dart';
import '../../domain/repositories/consignments_repository.dart';
import '../bloc/consignment_detail_bloc.dart';
import '../bloc/consignment_detail_event.dart';
import '../bloc/consignment_detail_state.dart';
import '../../domain/repositories/consignment_receipt_files.dart';
import '../bloc/receipt_export_bloc.dart';
import '../widgets/consignment_receipt_sheet.dart';

class ConsignmentDetailPage extends StatefulWidget {
  final String id;
  final ConsignmentsRepository repository;
  final ConsignmentReceiptFiles receiptFiles;
  final StoresRepository storesRepository;
  const ConsignmentDetailPage({
    super.key,
    required this.id,
    required this.repository,
    required this.receiptFiles,
    required this.storesRepository,
  });

  @override
  State<ConsignmentDetailPage> createState() => _ConsignmentDetailPageState();
}

class _ConsignmentDetailPageState extends State<ConsignmentDetailPage> {
  final _scrollController = ScrollController();
  final Map<String, Future<List<int>>> _photos = {};
  final Map<String, Future<List<int>>> _storePhotos = {};
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    context.read<ConsignmentDetailBloc>().add(
      ConsignmentDetailRequested(widget.id),
    );
  }

  void _back() => context.pop(_changed);

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<List<int>>? _storePhoto(String storeId, bool hasPhoto) => hasPhoto
      ? _storePhotos.putIfAbsent(
          storeId,
          () => widget.storesRepository.photo(storeId),
        )
      : null;

  Widget _storePhotoView(ConsignmentDetail detail) {
    Widget fallback = Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: const Color(0xFFF2F3EF),
        borderRadius: BorderRadius.circular(13),
      ),
      child: const Icon(
        Icons.store_rounded,
        color: Color(0xFF727A72),
        size: 26,
      ),
    );
    final future = _storePhoto(detail.storeId, detail.storeHasPhoto);
    if (future == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: SizedBox(
        width: 52,
        height: 52,
        child: FutureBuilder<List<int>>(
          future: future,
          builder: (context, snapshot) => snapshot.hasData
              ? Image.memory(
                  Uint8List.fromList(snapshot.data!),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback,
                )
              : fallback,
        ),
      ),
    );
  }

  Future<void> _cancel() async {
    final result = await showModalBottomSheet<(String, String?)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _CancelSheet(),
    );
    if (result == null || !mounted) return;
    context.read<ConsignmentDetailBloc>().add(
      ConsignmentVoidRequested(widget.id, result.$1, result.$2),
    );
  }

  Future<void> _openMaps(ConsignmentDetail detail) async {
    final url = detail.storeMapsUrl;
    if (url == null) {
      await showAppDialog<void>(
        context: context,
        builder: (dialogContext) => AppDialog(
          icon: Icons.map_outlined,
          title: 'Link Google Maps Belum Diatur',
          message:
              'Maaf, link Google Maps belum di setting. Silahkan setting di '
              'Lainnya >> Mitra Toko >> isi dibagian link Google Maps atau '
              'salin tautan dari Google Maps.',
          actions: [
            AppDialogAction(
              label: 'Mengerti',
              primary: true,
              onPressed: () => Navigator.pop(dialogContext),
            ),
          ],
        ),
      );
      return;
    }
    final launched = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tautan Google Maps tidak dapat dibuka.')),
      );
    }
  }

  Future<void> _editDraft(ConsignmentDetail detail) async {
    final result = await context.push<ConsignmentFormResult>(
      AppRoutes.consignmentForm,
      extra: detail,
    );
    if (result != null && mounted) {
      _changed = true;
      context.read<ConsignmentDetailBloc>().add(
        ConsignmentDetailRequested(widget.id),
      );
    }
  }

  Future<void> _receipt(ConsignmentReceipt receipt) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider(
        create: (_) => ReceiptExportBloc(widget.receiptFiles, receipt),
        child: ConsignmentReceiptSheet(receipt: receipt),
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<ConsignmentDetailBloc, ConsignmentDetailState>(
    listenWhen: (previous, current) =>
        (current.error != null && current.error != previous.error) ||
        (!previous.voided && current.voided) ||
        (previous.receipt == null && current.receipt != null),
    listener: (context, state) {
      if (state.error != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(state.error!)));
      }
      if (state.voided) {
        _changed = true;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Penitipan dibatalkan.')));
      }
      if (state.receipt != null) _receipt(state.receipt!);
    },
    builder: (context, state) {
      final detail = state.detail;
      return Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              AppScrollAwareHeader(
                controller: _scrollController,
                child: ColoredBox(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: _back,
                          icon: const Icon(Icons.arrow_back_ios_new_rounded),
                        ),
                        const Expanded(
                          child: Text(
                            'Detail Penitipan',
                            style: appHeaderTitleStyle,
                          ),
                        ),
                        if (detail != null && detail.status == 'draft')
                          IconButton(
                            onPressed: () => _editDraft(detail),
                            tooltip: 'Edit draft',
                            icon: const Icon(Icons.edit_outlined),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (state.loading && detail == null)
                const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (detail == null)
                Expanded(
                  child: Center(
                    child: TextButton(
                      onPressed: () => context
                          .read<ConsignmentDetailBloc>()
                          .add(ConsignmentDetailRequested(widget.id)),
                      child: const Text('Muat ulang detail'),
                    ),
                  ),
                )
              else ...[
                Expanded(
                  child: ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFE2E8E3)),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Row(
                          children: [
                            _storePhotoView(detail),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    detail.storeName,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    detail.documentNo,
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _status(detail.status),
                            const SizedBox(width: 4),
                            IconButton(
                              onPressed: () => _openMaps(detail),
                              tooltip: 'Buka lokasi toko',
                              style: IconButton.styleFrom(
                                foregroundColor: AppColors.primary,
                              ),
                              icon: const Icon(
                                Icons.directions_outlined,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _info(
                        Icons.calendar_month_outlined,
                        'Tanggal Penitipan',
                        _date(detail.consignmentDate),
                      ),
                      _info(
                        Icons.event_available_outlined,
                        'Tanggal Kedaluwarsa',
                        detail.items.isEmpty
                            ? '-'
                            : _date(
                                detail.items
                                    .map((item) => item.expiryDate)
                                    .reduce((a, b) => a.isBefore(b) ? a : b),
                              ),
                      ),
                      _info(
                        Icons.view_in_ar_outlined,
                        'Total Produk',
                        '${detail.items.length} produk',
                      ),
                      _info(
                        Icons.layers_outlined,
                        'Total Unit',
                        '${detail.totalQty} unit',
                      ),
                      _info(
                        Icons.sell_outlined,
                        'Nilai Barang',
                        _money(detail.totalValue),
                      ),
                      if (detail.notes?.isNotEmpty == true)
                        _info(Icons.notes_rounded, 'Catatan', detail.notes!),
                      if (detail.voidReason?.isNotEmpty == true)
                        _info(
                          Icons.info_outline,
                          'Alasan Pembatalan',
                          detail.voidReason!,
                        ),
                      const SizedBox(height: 22),
                      Text(
                        'Daftar Produk (${detail.items.length})',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 9),
                      for (final item in detail.items) _item(item),
                      const SizedBox(height: 8),
                      const Text(
                        'Nilai barang titipan, bukan tagihan penjualan final.',
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if (detail.status != 'voided')
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (detail.status == 'confirmed') ...[
                            FilledButton.icon(
                              onPressed: state.busy
                                  ? null
                                  : () => context
                                        .read<ConsignmentDetailBloc>()
                                        .add(
                                          ConsignmentReceiptRequested(
                                            widget.id,
                                          ),
                                        ),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                minimumSize: const Size.fromHeight(48),
                              ),
                              icon: const Icon(Icons.print_outlined),
                              label: const Text('Cetak Struk'),
                            ),
                            const SizedBox(height: 8),
                          ],
                          if (detail.status == 'draft') ...[
                            FilledButton(
                              onPressed: state.busy
                                  ? null
                                  : () => _editDraft(detail),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                minimumSize: const Size.fromHeight(48),
                              ),
                              child: const Text('Edit Draft'),
                            ),
                            const SizedBox(height: 8),
                          ],
                          if (detail.voidable)
                            OutlinedButton.icon(
                              onPressed: state.busy ? null : _cancel,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(
                                  color: AppColors.primary,
                                ),
                                minimumSize: const Size.fromHeight(48),
                              ),
                              icon: const Icon(Icons.cancel_outlined),
                              label: const Text('Batalkan Penitipan'),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      );
    },
  );

  Widget _info(IconData icon, String label, String value) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Color(0xFFE7EBE8))),
    ),
    child: Row(
      children: [
        Icon(icon, size: 22, color: const Color(0xFF303733)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _item(ConsignmentDetailItem item) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0xFFE7EBE8)),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        SizedBox(
          width: 55,
          height: 55,
          child: FutureBuilder<List<int>>(
            future: _photos.putIfAbsent(
              item.productId,
              () => widget.repository.photo(item.productId),
            ),
            builder: (_, snapshot) => snapshot.hasData
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.memory(
                      Uint8List.fromList(snapshot.data!),
                      fit: BoxFit.cover,
                    ),
                  )
                : const Icon(
                    Icons.view_in_ar_outlined,
                    color: AppColors.primary,
                  ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.productName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(
                'Harga Titip ${_money(item.unitPrice)}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              Text(
                'Kedaluwarsa ${_date(item.expiryDate)}',
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ],
          ),
        ),
        Text(
          '${item.quantity} ${item.unit}',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );

  Widget _status(String status) {
    final color = status == 'confirmed'
        ? AppColors.primary
        : status == 'draft'
        ? const Color(0xFFA66306)
        : AppColors.muted;
    final label = status == 'confirmed'
        ? 'Dikonfirmasi'
        : status == 'draft'
        ? 'Draft'
        : 'Dibatalkan';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }

  static String _date(DateTime date) =>
      '${date.toLocal().day}/${date.toLocal().month}/${date.toLocal().year}';
  static String _money(int value) =>
      'Rp${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
}

class _CancelSheet extends StatefulWidget {
  const _CancelSheet();
  @override
  State<_CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState extends State<_CancelSheet> {
  String? _reason;
  final _notes = TextEditingController();
  static const _reasons = [
    'Salah input',
    'Toko menolak',
    'Produk batal dikirim',
    'Lainnya',
  ];
  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickReason() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ReasonPickerSheet(reasons: _reasons, selected: _reason),
    );
    if (selected != null && mounted) setState(() => _reason = selected);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      8,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 16,
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFDDE2DE),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Batalkan Penitipan',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                tooltip: 'Tutup',
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const Text(
            'Penitipan akan dibatalkan dan tidak dapat diaktifkan kembali.',
            style: TextStyle(fontSize: 14, color: AppColors.muted, height: 1.4),
          ),
          const SizedBox(height: 16),
          const Text(
            'Alasan Pembatalan *',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 7),
          InkWell(
            onTap: _pickReason,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 54,
              padding: const EdgeInsets.fromLTRB(14, 0, 12, 0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFD7DADD)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _reason ?? 'Pilih alasan pembatalan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _reason == null
                            ? AppColors.muted
                            : AppColors.ink,
                      ),
                    ),
                  ),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.softGreen,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Catatan (Opsional)',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 7),
          TextField(
            controller: _notes,
            maxLength: 500,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: 'Contoh: perubahan jumlah atau tanggal',
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.muted,
                    side: const BorderSide(color: AppColors.border),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text(
                    'Tidak, Kembali',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: _reason == null
                      ? null
                      : () => Navigator.pop(context, (
                          _reason!,
                          _notes.text.trim().isEmpty
                              ? null
                              : _notes.text.trim(),
                        )),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text(
                    'Batalkan Penitipan',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _ReasonPickerSheet extends StatelessWidget {
  final List<String> reasons;
  final String? selected;
  const _ReasonPickerSheet({required this.reasons, required this.selected});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      8,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 16,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFFDDE2DE),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Pilih Alasan',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            IconButton(
              onPressed: () => Navigator.pop(context),
              tooltip: 'Tutup',
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ListView.separated(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          itemCount: reasons.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final reason = reasons[index];
            final checked = reason == selected;
            return InkWell(
              onTap: () => Navigator.pop(context, reason),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        reason,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: checked
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: checked ? AppColors.primary : AppColors.ink,
                        ),
                      ),
                    ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: checked ? AppColors.primary : Colors.white,
                        border: Border.all(
                          color: checked
                              ? AppColors.primary
                              : const Color(0xFFCDD5CF),
                          width: 1.5,
                        ),
                      ),
                      child: checked
                          ? const Icon(
                              Icons.check_rounded,
                              size: 19,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
      ],
    ),
  );
}
