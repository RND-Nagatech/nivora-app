import '../../penitipan/domain/entities/receipt_format.dart';
import 'inspection.dart';

/// Satu baris nota hasil pengecekan bergaya thermal receipt.
class InspectionReceiptLine {
  final String text;
  final bool bold;
  const InspectionReceiptLine(this.text, {this.bold = false});
}

/// Formatter bersama untuk nota hasil pengecekan. Seluruh media output
/// (pratinjau, PDF, cetak Bluetooth) memakai susunan yang sama; perbedaan
/// hanya lebar karakter sesuai media/kertas. Baris yang melebihi lebar
/// dibungkus tanpa memotong kata.
abstract final class InspectionReceiptFormatter {
  static const _infoField = 14;
  static const _detailField = 11;
  static const _sisaField = 15;

  static List<InspectionReceiptLine> format(
    InspectionReceipt receipt, {
    required int width,
  }) {
    final lines = <InspectionReceiptLine>[];
    final dashes = InspectionReceiptLine('-' * width);

    String centered(String text) {
      if (text.length >= width) return text;
      final left = (width - text.length) ~/ 2;
      return (' ' * left + text).padRight(width).trimRight();
    }

    String pair(String left, String right) {
      final half = width ~/ 2;
      final l = (half - left.length) ~/ 2;
      final r = (half - right.length) ~/ 2;
      final leftPadded = ' ' * l + left;
      final rightPadded = ' ' * r + right;
      return '${leftPadded.padRight(half)}${rightPadded.padRight(half)}'
          .trimRight();
    }

    List<String> wrapText(String text, {required int limit}) {
      if (text.length <= limit) return [text];
      final chunks = <String>[];
      var remaining = text;
      while (remaining.length > limit) {
        final space = remaining.lastIndexOf(' ', limit);
        final end = space > 0 ? space : limit;
        chunks.add(remaining.substring(0, end).trimRight());
        remaining = remaining.substring(end).trimLeft();
      }
      if (remaining.isNotEmpty) chunks.add(remaining);
      return chunks;
    }

    void addWrapped(String text, {int indent = 0, bool bold = false}) {
      final prefix = ' ' * indent;
      for (final chunk in wrapText(text, limit: width - indent)) {
        lines.add(InspectionReceiptLine('$prefix$chunk', bold: bold));
      }
    }

    void labeled(String label, String value, int field, {bool bold = false}) {
      final head = '${label.padRight(field)}:';
      if ('$head $value'.length <= width) {
        lines.add(InspectionReceiptLine('$head $value', bold: bold));
        return;
      }
      lines.add(InspectionReceiptLine(head));
      addWrapped(value, indent: 2, bold: bold);
    }

    void detail(String label, String value, {bool bold = false}) =>
        labeled(label, value, _detailField, bold: bold);
    void sisa(String label, String value) => labeled(label, value, _sisaField);

    // 1. Header
    lines.add(
      InspectionReceiptLine(centered(receipt.businessName), bold: true),
    );
    if (receipt.phone?.isNotEmpty == true) {
      lines.add(InspectionReceiptLine(centered(receipt.phone!)));
    }
    if (receipt.address?.isNotEmpty == true) {
      lines.add(InspectionReceiptLine(centered(receipt.address!)));
    }
    lines.add(InspectionReceiptLine(centered('HASIL PENGECEKAN'), bold: true));
    lines.add(dashes);

    // 2. Informasi transaksi. Lebar kolom label disesuaikan dengan nilai
    // terpanjang agar No. Trx/Tanggal/Mitra selalu satu baris dan kolom
    // titik dua tetap sejajar pada setiap lebar kertas.
    final infoField =
        (width -
                2 -
                [
                  receipt.documentNo.length,
                  ReceiptFormat.date(receipt.inspectionDate).length,
                  receipt.storeName.length,
                ].reduce((a, b) => a > b ? a : b))
            .clamp(7, _infoField);
    labeled('No. Trx', receipt.documentNo, infoField);
    labeled('Tanggal', ReceiptFormat.date(receipt.inspectionDate), infoField);
    labeled('Mitra', receipt.storeName, infoField);
    lines.add(dashes);

    // 3–4. Rincian produk dan sisa barang, per produk
    for (final item in receipt.items) {
      addWrapped(item.productName, bold: true);
      detail('Awal', '${item.qtyBefore} ${item.unit}');
      detail('Terjual', '${item.sold} ${item.unit}');
      detail('Sisa', '${item.qtyBefore - item.sold} ${item.unit}');
      detail('Harga', ReceiptFormat.money(item.unitPrice));
      detail(
        'Tagihan',
        ReceiptFormat.money(item.sold * item.unitPrice),
        bold: true,
      );
      sisa('Tetap di Toko', '${item.remainAtStore} ${item.unit}');
      sisa('Dibawa Pulang', '${item.returned} ${item.unit}');
      sisa('Dimusnahkan', '${item.destroyed} ${item.unit}');
      if (item.destroyed > 0 && item.destructionReason?.isNotEmpty == true) {
        sisa('Alasan', item.destructionReason!);
      }
      if (item.variance > 0) {
        sisa('Selisih', '${item.variance} ${item.unit}');
      }
      if (item.notes?.isNotEmpty == true) {
        sisa('Catatan', item.notes!);
      }
      lines.add(dashes);
    }

    // 5. Total tagihan
    final totalLabel = 'TOTAL TAGIHAN';
    final totalValue = ReceiptFormat.money(receipt.totalBill);
    if (totalLabel.length + 1 + totalValue.length > width) {
      lines.add(InspectionReceiptLine(totalLabel, bold: true));
      lines.add(
        InspectionReceiptLine(
          totalValue.padLeft(width).trimRight(),
          bold: true,
        ),
      );
    } else {
      final gap = ' ' * (width - totalLabel.length - totalValue.length);
      lines.add(
        InspectionReceiptLine('$totalLabel$gap$totalValue', bold: true),
      );
    }
    lines.add(dashes);

    // 6. Footer dan tanda tangan
    final footer = receipt.footer?.isNotEmpty == true
        ? receipt.footer!
        : 'Terimakasih sudah berbelanja ditoko kami.';
    for (final chunk in wrapText(footer, limit: width)) {
      lines.add(InspectionReceiptLine(centered(chunk)));
    }
    lines.add(const InspectionReceiptLine(''));
    lines.add(InspectionReceiptLine(pair('Pihak Titipan.', 'Pihak Toko.')));
    lines.add(const InspectionReceiptLine(''));
    lines.add(const InspectionReceiptLine(''));
    lines.add(const InspectionReceiptLine(''));
    lines.add(InspectionReceiptLine(pair('(............)', '(............)')));
    return lines;
  }
}
