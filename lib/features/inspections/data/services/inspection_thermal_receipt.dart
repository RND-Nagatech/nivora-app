import 'dart:convert';

import '../../domain/inspection.dart';
import '../../domain/inspection_receipt_formatter.dart';

/// ESC/POS untuk nota hasil pengecekan. Memakai formatter nota bersama;
/// lebar karakter 32 (58mm) atau 48 (80mm) dan baris tebal memakai
/// perintah bold ESC/POS standar.
abstract final class InspectionThermalReceipt {
  static const _init = [27, 64];
  static const _boldOn = [27, 69, 1];
  static const _boldOff = [27, 69, 0];

  static List<int> encode(
    InspectionReceipt receipt, {
    int paperWidth = 58,
    bool init = true,
  }) {
    final width = paperWidth == 80 ? 48 : 32;
    final lines = InspectionReceiptFormatter.format(receipt, width: width);
    final bytes = <int>[if (init) ..._init];
    for (final line in lines) {
      bytes.addAll(line.bold ? _boldOn : _boldOff);
      bytes.addAll(
        ascii.encode(line.text.replaceAll(RegExp(r'[^\x20-\x7E\n]'), '?')),
      );
      bytes.add(10);
    }
    bytes.addAll(_boldOff);
    bytes.addAll([10, 10, 10]);
    return bytes;
  }
}
