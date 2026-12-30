import 'package:file_saver/file_saver.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../penitipan/domain/entities/receipt_format.dart';
import '../../../printer/domain/escpos_logo.dart';
import '../../../printer/domain/printer_repository.dart';
import '../../domain/inspection.dart';
import '../../domain/repositories/inspection_receipt_files.dart';
import 'inspection_thermal_receipt.dart';

class PdfInspectionReceiptFiles implements InspectionReceiptFiles {
  final PrinterRepository printer;
  const PdfInspectionReceiptFiles(this.printer);

  @override
  Future<void> printBluetooth(InspectionReceipt receipt) async {
    if (printer.connected == null) {
      throw const PrinterConnectionRequired();
    }
    if (!await printer.requestPermissions()) {
      throw StateError('Izinkan akses Bluetooth untuk mencetak.');
    }
    final paper = await printer.paperWidth();
    // Urutan: init dulu, lalu logo raster, lalu teks tanpa init kedua.
    // ESC @ di tengah aliran membatalkan buffer printer sehingga seluruh
    // kiriman diabaikan. Bila raster gagal, kirim teks saja.
    List<int> payload;
    try {
      final logo = receipt.logo != null
          ? await escPosLogo(receipt.logo!)
          : const <int>[];
      payload = [
        27,
        64,
        if (logo.isNotEmpty) ...[...logo, 10, 10],
        ...InspectionThermalReceipt.encode(
          receipt,
          paperWidth: paper,
          init: false,
        ),
      ];
    } catch (_) {
      payload = InspectionThermalReceipt.encode(receipt, paperWidth: paper);
    }
    await printer.write(payload);
  }

  String _filename(InspectionReceipt receipt) {
    final id = receipt.documentNo.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return 'Hasil-Pengecekan-$id.pdf';
  }

  @override
  Future<bool> save(InspectionReceipt receipt) async {
    final bytes = await _generate(receipt);
    final result = await FileSaver.instance.saveAs(
      name: _filename(receipt).replaceFirst(RegExp(r'\.pdf$'), ''),
      bytes: bytes,
      fileExtension: 'pdf',
      mimeType: MimeType.pdf,
    );
    return result != null;
  }

  @override
  Future<void> share(InspectionReceipt receipt) async {
    final bytes = await _generate(receipt);
    await Printing.sharePdf(bytes: bytes, filename: _filename(receipt));
  }

  @override
  Future<void> print(InspectionReceipt receipt) async {
    final bytes = await _generate(receipt);
    await Printing.layoutPdf(
      name: _filename(receipt),
      format: PdfPageFormat(
        80 * PdfPageFormat.mm,
        210 * PdfPageFormat.mm,
        marginAll: 5 * PdfPageFormat.mm,
      ),
      onLayout: (_) async => bytes,
    );
  }

  Future<Uint8List> _generate(InspectionReceipt receipt) async {
    // Gaya PDF mengikuti struk Penitipan: font NotoSans, halaman 80mm,
    // baris label-nilai, dan pemisah; hasil cetak Bluetooth tetap memakai
    // format thermal receipt tersendiri.
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/receipt_fonts/NotoSans-Regular.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/receipt_fonts/NotoSans-Bold.ttf'),
    );
    final pdf = pw.Document();
    final normalStyle = pw.TextStyle(font: regular, fontSize: 9);
    final boldStyle = pw.TextStyle(font: bold, fontSize: 9);
    final totalStyle = pw.TextStyle(font: bold, fontSize: 10);
    pw.Widget rule() => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 5),
      child: pw.Divider(thickness: 0.6, height: 1),
    );
    pw.Widget info(String label, String value, {pw.TextStyle? valueStyle}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 3),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(width: 68, child: pw.Text(label, style: normalStyle)),
              pw.Text(': ', style: normalStyle),
              pw.Expanded(
                child: pw.Text(value, style: valueStyle ?? normalStyle),
              ),
            ],
          ),
        );
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat(
          80 * PdfPageFormat.mm,
          210 * PdfPageFormat.mm,
          marginAll: 5 * PdfPageFormat.mm,
        ),
        maxPages: 100,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        build: (_) => [
          if (receipt.logo != null)
            pw.Center(
              child: pw.Image(pw.MemoryImage(receipt.logo!), height: 44),
            ),
          pw.Center(
            child: pw.Text(
              receipt.businessName,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(font: bold, fontSize: 14),
            ),
          ),
          if (receipt.phone?.isNotEmpty == true)
            pw.Center(child: pw.Text(receipt.phone!, style: normalStyle)),
          if (receipt.address?.isNotEmpty == true)
            pw.Center(
              child: pw.Text(
                receipt.address!,
                textAlign: pw.TextAlign.center,
                style: normalStyle,
              ),
            ),
          pw.Center(
            child: pw.Text(
              'Hasil Pengecekan',
              style: pw.TextStyle(font: bold, fontSize: 11),
            ),
          ),
          rule(),
          info('No. Trx', receipt.documentNo),
          info('Tanggal', ReceiptFormat.date(receipt.inspectionDate)),
          info('Mitra', receipt.storeName),
          rule(),
          for (final item in receipt.items) ...[
            pw.Text('${item.productName} (${item.unit})', style: boldStyle),
            info('Awal', '${item.qtyBefore} ${item.unit}'),
            info('Terjual', '${item.sold} ${item.unit}'),
            info('Sisa', '${item.qtyBefore - item.sold} ${item.unit}'),
            info('Harga', ReceiptFormat.money(item.unitPrice)),
            info(
              'Tagihan',
              ReceiptFormat.money(item.sold * item.unitPrice),
              valueStyle: boldStyle,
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
            rule(),
          ],
          pw.Row(
            children: [
              pw.Expanded(child: pw.Text('TOTAL TAGIHAN', style: totalStyle)),
              pw.Text(
                ReceiptFormat.money(receipt.totalBill),
                style: totalStyle,
              ),
            ],
          ),
          rule(),
          pw.Center(
            child: pw.Text(
              receipt.footer?.isNotEmpty == true
                  ? receipt.footer!
                  : 'Terimakasih sudah berbelanja ditoko kami.',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(font: regular, fontSize: 9),
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            children: [
              for (final label in ['Pihak Titipan', 'Pihak Toko'])
                pw.Expanded(
                  child: pw.Column(
                    children: [
                      pw.Text(label, style: normalStyle),
                      pw.SizedBox(height: 22),
                      pw.Container(
                        width: 58,
                        decoration: const pw.BoxDecoration(
                          border: pw.Border(bottom: pw.BorderSide(width: 0.6)),
                        ),
                        height: 1,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
    return pdf.save();
  }
}
