import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../utils/color.dart';
import '../../more/presentation/widgets/more_components.dart';
import '../domain/inspection.dart';
import '../domain/repositories/inspection_receipt_files.dart';
import 'inspection_form_bloc.dart';
import 'inspection_form_event.dart';
import 'inspection_form_state.dart';
import 'inspection_receipt_export_bloc.dart';
import 'widgets/inspection_components.dart';
import 'widgets/inspection_receipt_sheet.dart';
import 'widgets/inspection_review_sheet.dart';

class InspectionFormPage extends StatelessWidget {
  final String batchId;
  final InspectionMode mode;
  final InspectionsRepository repository;
  final InspectionReceiptFiles receiptFiles;
  const InspectionFormPage({
    super.key,
    required this.batchId,
    required this.mode,
    required this.repository,
    required this.receiptFiles,
  });
  void change(BuildContext context, InspectionAllocation allocation) => context
      .read<InspectionFormBloc>()
      .add(InspectionAllocationChanged(allocation));
  Future<void> review(BuildContext context, InspectionFormState state) async {
    FocusScope.of(context).unfocus();
    final validation = state.allocation.validate(state.batch!);
    if (validation != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(validation),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => InspectionReviewSheet(
        batch: state.batch!,
        allocation: state.allocation,
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<InspectionFormBloc>().add(const InspectionConfirmed());
    }
  }

  Future<void> _afterSave(
    BuildContext context,
    InspectionFormState state,
  ) async {
    final id = state.savedId;
    if (id == null) {
      if (context.mounted) context.pop(true);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Pengecekan $id berhasil disimpan.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    try {
      final receipt = await repository.receipt(id);
      if (!context.mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => BlocProvider(
          create: (_) => InspectionReceiptExportBloc(receiptFiles, receipt),
          child: InspectionReceiptSheet(receipt: receipt),
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Struk belum dapat dimuat. Buka menu Penjualan untuk mencetak ulang.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
    if (context.mounted) context.pop(true);
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<InspectionFormBloc, InspectionFormState>(
        listener: (context, state) {
          if (state.status == InspectionFormStatus.success) {
            _afterSave(context, state);
          }
        },
        builder: (context, state) => PopScope(
          canPop: state.status != InspectionFormStatus.saving,
          child: MoreScaffold(
            title: 'Hasil Pengecekan',
            child: _content(context, state),
          ),
        ),
      );
  Widget _content(BuildContext context, InspectionFormState state) {
    if (state.status == InspectionFormStatus.loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (state.batch == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.view_in_ar_outlined,
                size: 44,
                color: AppColors.muted,
              ),
              const SizedBox(height: 16),
              Text(
                state.error ?? 'Batch belum dapat dimuat.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              InspectionAction(
                label: 'Muat Ulang',
                onTap: () => context.read<InspectionFormBloc>().add(
                  InspectionFormOpened(batchId),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final batch = state.batch!;
    final a = state.allocation;
    final remaining = a.remaining(batch);
    final busy = state.status == InspectionFormStatus.saving;
    final enabled = !busy && !state.locked;
    Widget quantity(
      String key,
      String title,
      String description,
      IconData icon,
      Color color,
      int value,
      InspectionAllocation Function(int) update,
    ) => InspectionQuantity(
      key: ValueKey(key),
      label: title,
      description: description,
      unit: batch.unit,
      value: value,
      max: a.maxFor(batch, value),
      icon: icon,
      color: color,
      enabled: enabled,
      onChanged: (n) => change(context, update(n)),
    );
    final sold = quantity(
      'sold',
      'Terjual',
      'Jumlah penjualan yang sudah dicek',
      Icons.shopping_bag_outlined,
      AppColors.primary,
      a.sold,
      (v) => a.copyWith(sold: v),
    );
    final returned = quantity(
      'returned',
      'Dibawa pulang',
      'Dikonfirmasi lagi saat diterima fisik',
      Icons.local_shipping_outlined,
      AppColors.menuPurple,
      a.returned,
      (v) => a.copyWith(returned: v),
    );
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              InspectionPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.softGreen,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.storefront_outlined,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                batch.storeName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Colors.black,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                batch.consignmentId,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1, color: AppColors.border),
                    ),
                    Text(
                      batch.name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        InspectionBadge(
                          'Saldo ${batch.available} ${batch.unit}',
                        ),
                        InspectionBadge(
                          '${inspectionMoney(batch.unitPrice)} / ${batch.unit}',
                          color: AppColors.menuBlue,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          Icons.event_outlined,
                          size: 17,
                          color: batch.expired
                              ? AppColors.danger
                              : AppColors.muted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Kedaluwarsa ${inspectionDate(batch.expiryDate)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: batch.expired
                                  ? AppColors.danger
                                  : AppColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (batch.expired)
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Text(
                          'Batch sudah kedaluwarsa. Catat jumlah sesuai kondisi fisik dan prioritaskan penarikan barang yang masih berada di toko.',
                          style: TextStyle(
                            color: AppColors.danger,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Hitung Barang di Toko',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  if (mode == InspectionMode.withdrawal)
                    TextButton(
                      onPressed: enabled && remaining > 0
                          ? () => change(
                              context,
                              a.copyWith(
                                returned:
                                    (batch.available -
                                            a.sold -
                                            a.destroyed -
                                            a.variance)
                                        .clamp(0, batch.available),
                              ),
                            )
                          : null,
                      child: const Text(
                        'Tarik Semua Sisa',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const Text(
                'Masukkan hasil pengecekan fisik. Sisa di toko dihitung otomatis.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.muted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 10),
              InspectionPanel(
                child: Column(
                  children: [
                    if (mode == InspectionMode.withdrawal) returned else sold,
                    const Divider(height: 1, color: AppColors.border),
                    if (mode == InspectionMode.withdrawal) sold else returned,
                    const Divider(height: 1, color: AppColors.border),
                    quantity(
                      'destroyed',
                      'Dimusnahkan',
                      'Barang rusak atau tidak layak jual',
                      Icons.delete_outline_rounded,
                      AppColors.danger,
                      a.destroyed,
                      (v) => a.copyWith(destroyed: v),
                    ),
                    if (a.destroyed > 0) ...[
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Alasan pemusnahan',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final reason in [
                            'Kedaluwarsa',
                            'Basi',
                            'Rusak',
                            'Bocor',
                            'Kemasan rusak',
                          ])
                            InkWell(
                              onTap: enabled
                                  ? () => change(
                                      context,
                                      a.copyWith(reason: reason),
                                    )
                                  : null,
                              borderRadius: BorderRadius.circular(9),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: a.reason == reason
                                      ? const Color(0xFFFFEEEE)
                                      : AppColors.background,
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(
                                    color: a.reason == reason
                                        ? AppColors.danger
                                        : AppColors.border,
                                  ),
                                ),
                                child: Text(
                                  reason,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: a.reason == reason
                                        ? AppColors.danger
                                        : AppColors.muted,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      InspectionReasonInput(
                        value: a.reason,
                        enabled: enabled,
                        onChanged: (value) =>
                            change(context, a.copyWith(reason: value)),
                      ),
                      const SizedBox(height: 14),
                    ],
                    const Divider(height: 1, color: AppColors.border),
                    quantity(
                      'variance',
                      'Selisih kurang',
                      'Barang hilang atau belum diketahui',
                      Icons.help_outline_rounded,
                      AppColors.menuGold,
                      a.variance,
                      (v) => a.copyWith(variance: v),
                    ),
                    if (a.variance > 0)
                      TextFormField(
                        initialValue: a.notes,
                        enabled: enabled,
                        maxLength: 500,
                        maxLines: 2,
                        onChanged: (v) => change(context, a.copyWith(notes: v)),
                        decoration: InputDecoration(
                          labelText: 'Catatan selisih',
                          hintText: 'Jelaskan penyebab selisih barang',
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: remaining < 0
                            ? const Color(0xFFFFEEEE)
                            : AppColors.softGreen,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Tetap di toko',
                              style: TextStyle(
                                color: remaining < 0
                                    ? AppColors.danger
                                    : AppColors.deepGreen,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            remaining < 0
                                ? 'Melebihi saldo'
                                : '$remaining ${batch.unit}',
                            style: TextStyle(
                              color: remaining < 0
                                  ? AppColors.danger
                                  : AppColors.deepGreen,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              InspectionPanel(
                color: AppColors.softGreen,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Penjualan dari pengecekan ini',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepGreen,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      inspectionMoney(a.sold * batch.unitPrice),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.deepGreen,
                        fontSize: 28,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${a.sold} ${batch.unit} × ${inspectionMoney(batch.unitPrice)}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Barang kembali, dimusnahkan, dan selisih dicatat terpisah dari nilai penjualan.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (state.error != null) ...[
                const SizedBox(height: 16),
                InspectionPanel(
                  color: const Color(0xFFFFF5F3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.error!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          height: 1.5,
                        ),
                      ),
                      if (state.locked)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            'Hasil penyimpanan belum dapat dipastikan. Coba lagi dengan data yang sama agar transaksi tetap tercatat satu kali.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                              height: 1.5,
                            ),
                          ),
                        ),
                      if (!state.locked)
                        TextButton(
                          onPressed: busy
                              ? null
                              : () => context.read<InspectionFormBloc>().add(
                                  InspectionFormOpened(batchId),
                                ),
                          child: const Text('Muat Ulang Batch'),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: InspectionAction(
            label: busy
                ? 'Menyimpan...'
                : state.locked
                ? 'Coba Simpan Lagi'
                : 'Tinjau Pengecekan',
            busy: busy,
            onTap: busy
                ? null
                : state.locked
                ? () => context.read<InspectionFormBloc>().add(
                    const InspectionConfirmed(),
                  )
                : () => review(context, state),
          ),
        ),
      ],
    );
  }
}
