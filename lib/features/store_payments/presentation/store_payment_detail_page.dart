import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/widgets/app_date_picker.dart';
import '../../../shared/widgets/app_search_dropdown.dart';
import '../../../shared/widgets/rupiah_text_field.dart';
import '../../../utils/currency_input.dart';
import '../../../utils/color.dart';
import '../../more/presentation/widgets/more_components.dart';
import '../../reports/domain/entities/report_table.dart';
import '../domain/store_payment.dart';
import 'store_payments_bloc.dart';
import 'store_payments_event.dart';
import 'store_payments_page.dart';
import 'store_payments_state.dart';

class StorePaymentDetailPage extends StatefulWidget {
  final String id;
  const StorePaymentDetailPage({super.key, required this.id});
  @override
  State<StorePaymentDetailPage> createState() => _StorePaymentDetailPageState();
}

class _StorePaymentDetailPageState extends State<StorePaymentDetailPage> {
  final amount = TextEditingController();
  final reference = TextEditingController();
  String method = 'cash';
  DateTime? paidAt;
  String? validation;
  @override
  void initState() {
    super.initState();
    context.read<StorePaymentsBloc>().add(
      StorePaymentDetailRequested(widget.id),
    );
  }

  @override
  void dispose() {
    amount.dispose();
    reference.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final today = DateTime.now();
    final selected = await showAppDatePicker(
      context,
      title: 'Tanggal Pembayaran',
      description: 'Pilih tanggal uang diterima dari toko.',
      confirmLabel: 'Pakai Tanggal',
      allowTodayShortcut: true,
      todayLabel: 'Hari ini',
      initialDate: paidAt ?? today,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (mounted && selected != null) {
      setState(
        () => paidAt = DateUtils.isSameDay(selected, DateTime.now())
            ? null
            : selected,
      );
    }
  }

  void submit(StoreSettlement detail) {
    final value = RupiahInputFormatter.parse(amount.text);
    if (value < 1 || value > detail.outstanding) {
      setState(
        () => validation =
            'Masukkan nominal antara Rp1 dan ${ReportFormat.money(detail.outstanding)}.',
      );
      return;
    }
    setState(() => validation = null);
    FocusScope.of(context).unfocus();
    context.read<StorePaymentsBloc>().add(
      StorePaymentSubmitted(
        StorePaymentInput(widget.id, value, method, reference.text, paidAt),
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<StorePaymentsBloc, StorePaymentsState>(
    listener: (context, state) {
      if (state.status == StorePaymentsStatus.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pembayaran berhasil dicatat.')),
        );
        Navigator.of(context).pop(true);
      }
    },
    builder: (context, state) {
      final detail = state.detail;
      final busy = state.status == StorePaymentsStatus.saving;
      return PopScope(
        canPop: !busy && !state.locked,
        child: MoreScaffold(
          title: 'Detail Pembayaran',
          child: detail == null
              ? Center(
                  child: state.status == StorePaymentsStatus.failure
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              state.error ?? 'Tagihan belum dapat dimuat.',
                              textAlign: TextAlign.center,
                            ),
                            TextButton(
                              onPressed: () => context
                                  .read<StorePaymentsBloc>()
                                  .add(StorePaymentDetailRequested(widget.id)),
                              child: const Text('Coba lagi'),
                            ),
                          ],
                        )
                      : const CircularProgressIndicator(),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  children: [
                    _summary(detail),
                    const SizedBox(height: 26),
                    if (detail.outstanding > 0) ...[
                      const Text(
                        'Catat pembayaran',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const _FieldLabel('Nominal Pembayaran'),
                      const SizedBox(height: 7),
                      RupiahTextField(
                        controller: amount,
                        hint: 'Contoh: 50.000',
                        enabled: !busy && !state.locked,
                        min: 1,
                        max: detail.outstanding,
                      ),
                      if (validation != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            validation!,
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: busy || state.locked
                              ? null
                              : () => setState(() {
                                  amount.text = RupiahInputFormatter.format(
                                    detail.outstanding,
                                  );
                                  validation = null;
                                }),
                          child: const Text('Isi sisa tagihan'),
                        ),
                      ),
                      const _FieldLabel('Metode Pembayaran'),
                      const SizedBox(height: 7),
                      IgnorePointer(
                        ignoring: busy || state.locked,
                        child: AppSearchDropdown<String>(
                          value: method,
                          items: const ['cash', 'transfer', 'qris', 'other'],
                          label: paymentMethodLabel,
                          hint: 'Pilih metode pembayaran',
                          searchHint: 'Cari metode pembayaran...',
                          onChanged: (value) => setState(() => method = value),
                        ),
                      ),
                      const SizedBox(height: 18),
                      MoreTextField(
                        controller: reference,
                        label: 'Referensi (Opsional)',
                        hint: 'Contoh: TRX-12345',
                        icon: Icons.receipt_long_outlined,
                        enabled: !busy && !state.locked,
                        maxLength: 120,
                      ),
                      const _FieldLabel('Tanggal Pembayaran'),
                      const SizedBox(height: 7),
                      _dateField(busy || state.locked),
                      const SizedBox(height: 6),
                      const Text(
                        'Pilih tanggal saat uang diterima dari toko.',
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                      const SizedBox(height: 20),
                      if (state.error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            state.error! +
                                (state.locked
                                    ? ' Coba ulang dengan data yang sama untuk memastikan hasilnya.'
                                    : ''),
                            style: const TextStyle(color: AppColors.danger),
                          ),
                        ),
                      MorePrimaryButton(
                        label: busy
                            ? 'Menyimpan...'
                            : state.locked
                            ? 'Coba ulang pembayaran'
                            : 'Simpan pembayaran',
                        onPressed: busy ? null : () => submit(detail),
                      ),
                      const SizedBox(height: 30),
                    ],
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 22),
                    const Text(
                      'Riwayat pembayaran',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (detail.payments.isEmpty) _historyEmpty(),
                    for (final p in detail.payments) _historyRow(p),
                    if (detail.paymentCount > detail.payments.length)
                      const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Text(
                          'Menampilkan 100 pembayaran terbaru.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ),
                  ],
                ),
        ),
      );
    },
  );
  Widget _summary(StoreSettlement detail) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.softGreen,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFD9ECD9)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white,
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
                    detail.storeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    detail.id,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Divider(height: 1, color: Color(0xFFD0E5D2)),
        const SizedBox(height: 12),
        _line('Total tagihan', detail.amount),
        _line('Sudah dibayar', detail.paid),
        _line('Sisa tagihan', detail.outstanding, prominent: true),
        const SizedBox(height: 8),
        Text(
          paymentStatus(detail.status),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ],
    ),
  );

  Widget _line(String label, int value, {bool prominent = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: prominent ? AppColors.ink : AppColors.muted,
            fontWeight: prominent ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        Text(
          ReportFormat.money(value),
          style: TextStyle(
            color: prominent ? AppColors.primary : AppColors.ink,
            fontSize: prominent ? 17 : 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  Widget _dateField(bool disabled) => InkWell(
    onTap: disabled ? null : pickDate,
    borderRadius: BorderRadius.circular(13),
    child: Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_month_outlined, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              paidAt == null
                  ? 'Hari ini'
                  : ReportFormat.date(paidAt!.toIso8601String()),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.primary,
          ),
        ],
      ),
    ),
  );

  Widget _historyEmpty() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(14),
    ),
    child: const Row(
      children: [
        Icon(Icons.receipt_long_outlined, color: AppColors.primary),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            'Belum ada pembayaran untuk tagihan ini.',
            style: TextStyle(color: AppColors.muted),
          ),
        ),
      ],
    ),
  );

  Widget _historyRow(StorePayment payment) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.softGreen,
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(
            Icons.payments_outlined,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                paymentMethodLabel(payment.method),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              Text(
                ReportFormat.date(payment.paidAt.toIso8601String()),
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              if (payment.reference != null && payment.reference!.isNotEmpty)
                Text(
                  payment.reference!,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        Text(
          ReportFormat.money(payment.amount),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
      ],
    ),
  );
}

String paymentMethodLabel(String method) => switch (method) {
  'cash' => 'Tunai',
  'transfer' => 'Transfer',
  'qris' => 'QRIS',
  _ => 'Lainnya',
};

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    ),
  );
}
