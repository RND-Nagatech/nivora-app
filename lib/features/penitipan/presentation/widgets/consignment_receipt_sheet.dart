import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../utils/color.dart';
import '../../domain/entities/consignment.dart';
import '../../domain/entities/receipt_format.dart';
import '../bloc/receipt_export_bloc.dart';

class ConsignmentReceiptSheet extends StatelessWidget {
  final ConsignmentReceipt receipt;
  const ConsignmentReceiptSheet({super.key, required this.receipt});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ReceiptExportBloc, ReceiptExportState>(
      listenWhen: (previous, current) =>
          current.needsPrinter && !previous.needsPrinter,
      listener: (context, state) async {
        final bloc = context.read<ReceiptExportBloc>();
        final connected = await context.push<bool>(
          '/more/printer?returnToReceipt=1',
        );
        if (context.mounted && connected == true && !bloc.isClosed) {
          bloc.add(
            ReceiptExportRequested(
              state.textOnly
                  ? ReceiptExportAction.bluetoothText
                  : ReceiptExportAction.bluetooth,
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
                        'Bukti Penitipan',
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
                    child: _ReceiptPaper(receipt: receipt),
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
                        : () => context.read<ReceiptExportBloc>().add(
                            const ReceiptExportRequested(
                              ReceiptExportAction.share,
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
                            : () => context.read<ReceiptExportBloc>().add(
                                const ReceiptExportRequested(
                                  ReceiptExportAction.save,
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
                            : () => context.read<ReceiptExportBloc>().add(
                                const ReceiptExportRequested(
                                  ReceiptExportAction.bluetooth,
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
                      : () => context.read<ReceiptExportBloc>().add(
                          const ReceiptExportRequested(
                            ReceiptExportAction.bluetoothText,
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

class _ReceiptPaper extends StatelessWidget {
  final ConsignmentReceipt receipt;
  const _ReceiptPaper({required this.receipt});

  @override
  Widget build(BuildContext context) {
    final detail = receipt.detail;
    final expiries = detail.items
        .map((item) => ReceiptFormat.date(item.expiryDate))
        .toSet();
    const bold = TextStyle(
      fontWeight: FontWeight.w700,
      color: Color(0xff202522),
    );
    Widget rule() => const Divider(height: 22, color: Color(0xffd9dedb));
    Widget info(String label, String value) => Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 88, child: Text(label)),
          const Text(':  '),
          Expanded(child: Text(value)),
        ],
      ),
    );
    Widget row(List<String> values, {bool heading = false}) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            flex: [37, 12, 23, 28][i],
            child: Text(
              values[i],
              textAlign: i == 0 ? TextAlign.start : TextAlign.end,
              style: heading ? bold : null,
            ),
          ),
      ],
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
              'Bukti Penitipan Barang',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            rule(),
            info('No. Trx', detail.documentNo),
            info('Tanggal', ReceiptFormat.date(detail.consignmentDate)),
            info('Mitra', detail.storeName),
            rule(),
            row(['Produk', 'Qty', 'Harga', 'Total'], heading: true),
            rule(),
            for (final item in detail.items) ...[
              row([
                item.productName,
                '${item.quantity}',
                ReceiptFormat.number(item.unitPrice),
                ReceiptFormat.number(item.quantity * item.unitPrice),
              ]),
              if (expiries.length > 1)
                Text('Kedaluwarsa: ${ReceiptFormat.date(item.expiryDate)}'),
              const SizedBox(height: 8),
            ],
            rule(),
            Row(
              children: [
                const Expanded(
                  child: Text('Total Nilai Penitipan', style: bold),
                ),
                Text(ReceiptFormat.money(detail.totalValue), style: bold),
              ],
            ),
            rule(),
            if (expiries.length == 1) info('Kedaluwarsa', expiries.first),
            if (detail.notes?.trim().isNotEmpty == true)
              info('Catatan', detail.notes!.trim()),
            rule(),
            Text(
              receipt.footer?.isNotEmpty == true
                  ? receipt.footer!
                  : 'Barang ini dititipkan di toko dengan sistem konsinyasi.',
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
                        Container(
                          width: 76,
                          height: 1,
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: Color(0xff68736a)),
                            ),
                          ),
                        ),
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
