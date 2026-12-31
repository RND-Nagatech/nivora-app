import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../utils/color.dart';
import '../../../penitipan/domain/entities/receipt_format.dart';
import '../../domain/inspection.dart';
import '../inspection_receipt_export_bloc.dart';
import '../inspection_receipt_export_event.dart';
import '../inspection_receipt_export_state.dart';

class InspectionReceiptSheet extends StatelessWidget {
  final InspectionReceipt receipt;
  const InspectionReceiptSheet({super.key, required this.receipt});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<
      InspectionReceiptExportBloc,
      InspectionReceiptExportState
    >(
      listenWhen: (previous, current) =>
          current.needsPrinter && !previous.needsPrinter,
      listener: (context, state) async {
        final bloc = context.read<InspectionReceiptExportBloc>();
        final connected = await context.push<bool>(
          '/more/printer?returnToReceipt=1',
        );
        if (context.mounted && connected == true && !bloc.isClosed) {
          bloc.add(
            InspectionReceiptExportRequested(
              state.textOnly
                  ? InspectionReceiptExportAction.bluetoothText
                  : InspectionReceiptExportAction.bluetooth,
            ),
          );
        }
      },
      builder: (context, state) => SafeArea(
        top: false,
        child: FractionallySizedBox(
          heightFactor: 0.94,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Hasil Pengecekan',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                      tooltip: 'Tutup',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: SingleChildScrollView(
                    child: _InspectionReceiptPaper(receipt: receipt),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                    onPressed: state.busy
                        ? null
                        : () => context.read<InspectionReceiptExportBloc>().add(
                            const InspectionReceiptExportRequested(
                              InspectionReceiptExportAction.share,
                            ),
                          ),
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Bagikan PDF'),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: state.busy
                            ? null
                            : () => context
                                  .read<InspectionReceiptExportBloc>()
                                  .add(
                                    const InspectionReceiptExportRequested(
                                      InspectionReceiptExportAction.save,
                                    ),
                                  ),
                        icon: const Icon(Icons.download_outlined),
                        label: const Text('Unduh PDF'),
                      ),
                    ),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: state.busy
                            ? null
                            : () => context
                                  .read<InspectionReceiptExportBloc>()
                                  .add(
                                    const InspectionReceiptExportRequested(
                                      InspectionReceiptExportAction.bluetooth,
                                    ),
                                  ),
                        icon: const Icon(Icons.print_outlined),
                        label: const Text('Print'),
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: state.busy
                      ? null
                      : () => context.read<InspectionReceiptExportBloc>().add(
                          const InspectionReceiptExportRequested(
                            InspectionReceiptExportAction.bluetoothText,
                          ),
                        ),
                  child: const Text('Print teks saja'),
                ),
                if (state.message != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      state.message!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                if (state.busy) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InspectionReceiptPaper extends StatelessWidget {
  final InspectionReceipt receipt;
  const _InspectionReceiptPaper({required this.receipt});

  @override
  Widget build(BuildContext context) {
    const bold = TextStyle(
      fontWeight: FontWeight.w700,
      color: Color(0xff202522),
    );
    const totalStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w800,
      color: Color(0xff202522),
    );
    Widget rule() => const Divider(height: 22, color: Color(0xffd9dedb));
    Widget info(String label, String value, {TextStyle? valueStyle}) => Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 100, child: Text(label)),
          const Text(':  '),
          Expanded(child: Text(value, style: valueStyle)),
        ],
      ),
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xffdce3dd)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          fontSize: 12,
          height: 1.35,
          color: Color(0xff29332c),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (receipt.logo != null) ...[
              Center(
                child: Image.memory(
                  receipt.logo!,
                  height: 52,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 6),
            ],
            Text(
              receipt.businessName,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            if (receipt.phone?.isNotEmpty == true)
              Text(receipt.phone!, textAlign: TextAlign.center),
            if (receipt.address?.isNotEmpty == true)
              Text(receipt.address!, textAlign: TextAlign.center),
            const Text(
              'Hasil Pengecekan',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            rule(),
            info('No. Trx', receipt.documentNo),
            info('Tanggal', ReceiptFormat.date(receipt.inspectionDate)),
            info('Mitra', receipt.storeName),
            rule(),
            for (final item in receipt.items) ...[
              Text(
                '${item.productName} (${item.unit})',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 5),
              info('Awal', '${item.qtyBefore} ${item.unit}'),
              info('Terjual', '${item.sold} ${item.unit}'),
              info('Sisa', '${item.qtyBefore - item.sold} ${item.unit}'),
              info('Harga', ReceiptFormat.money(item.unitPrice)),
              info(
                'Tagihan',
                ReceiptFormat.money(item.sold * item.unitPrice),
                valueStyle: bold,
              ),
              info('Tetap di Toko', '${item.remainAtStore} ${item.unit}'),
              info('Dibawa Pulang', '${item.returned} ${item.unit}'),
              info('Dimusnahkan', '${item.destroyed} ${item.unit}'),
              if (item.destroyed > 0 &&
                  item.destructionReason?.isNotEmpty == true)
                info('Alasan', item.destructionReason!),
              if (item.variance > 0)
                info('Selisih', '${item.variance} ${item.unit}'),
              if (item.notes?.isNotEmpty == true) info('Catatan', item.notes!),
              const SizedBox(height: 10),
            ],
            rule(),
            Row(
              children: [
                const Expanded(child: Text('TOTAL TAGIHAN', style: totalStyle)),
                Text(ReceiptFormat.money(receipt.totalBill), style: totalStyle),
              ],
            ),
            rule(),
            Text(
              receipt.footer?.isNotEmpty == true
                  ? receipt.footer!
                  : 'Terimakasih sudah berbelanja ditoko kami.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                for (final label in ['Pihak Titipan', 'Pihak Toko'])
                  Expanded(
                    child: Column(
                      children: [
                        Text(label, textAlign: TextAlign.center),
                        const SizedBox(height: 28),
                        Container(height: 1, color: const Color(0xff9aa39c)),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
