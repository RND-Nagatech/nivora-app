import 'dart:convert';

import '../../domain/entities/consignment.dart';
import '../../domain/entities/receipt_format.dart';

/// ESC/POS text using the usual 32/48 character widths in standard font.
abstract final class ThermalReceipt {
  static List<int> encode(
    ConsignmentReceipt receipt, {
    int paperWidth = 58,
    bool init = true,
  }) {
    final width = paperWidth == 80 ? 48 : 32;
    final detail = receipt.detail;
    final rule = '-' * width;
    final lines = <String>[
      receipt.businessName,
      'Bukti Penitipan Barang',
      if (receipt.phone?.isNotEmpty == true) receipt.phone!,
      if (receipt.address?.isNotEmpty == true) receipt.address!,
      rule,
      'No. Trx: ${detail.documentNo}',
      'Tanggal: ${ReceiptFormat.date(detail.consignmentDate)}',
      'Mitra: ${detail.storeName}',
      rule,
      for (final item in detail.items) ...[
        item.productName,
        '${item.quantity} x ${ReceiptFormat.money(item.unitPrice)}',
        'Total: ${ReceiptFormat.money(item.quantity * item.unitPrice)}',
        'Kedaluwarsa: ${ReceiptFormat.date(item.expiryDate)}',
      ],
      rule,
      'Total Nilai Penitipan',
      ReceiptFormat.money(detail.totalValue),
      if (detail.notes?.trim().isNotEmpty == true)
        'Catatan: ${detail.notes!.trim()}',
      rule,
      receipt.footer?.isNotEmpty == true
          ? receipt.footer!
          : 'Barang ini dititipkan di toko dengan sistem konsinyasi.',
    ];
    final wrapped = [
      for (final line in lines)
        ..._wrap(line.replaceAll(RegExp(r'[^\x20-\x7E\n]'), '?'), width),
    ];
    final half = width ~/ 2;
    String pair(String left, String right) =>
        '${_center(left, half)}${_center(right, half)}'.trimRight();
    final text = [
      ...wrapped,
      '',
      pair('Pihak Titipan', 'Pihak Toko'),
      '',
      '',
      '',
      pair('(............)', '(............)'),
      '',
      '',
      '',
    ].join('\n');
    return [
      if (init) ...[27, 64],
      ...ascii.encode(text),
    ];
  }

  static String _center(String text, int width) {
    final left = (width - text.length) ~/ 2;
    return (' ' * left + text).padRight(width);
  }

  static Iterable<String> _wrap(String text, int width) sync* {
    for (var line in text.split('\n')) {
      while (line.length > width) {
        final space = line.lastIndexOf(' ', width);
        final end = space > 0 ? space : width;
        yield line.substring(0, end);
        line = line.substring(end).trimLeft();
      }
      yield line;
    }
  }
}
