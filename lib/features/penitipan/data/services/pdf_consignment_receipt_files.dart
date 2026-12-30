import '../../../printer/domain/escpos_logo.dart';
import '../../../printer/domain/printer_repository.dart';
import 'thermal_receipt.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../domain/entities/consignment.dart';
import '../../domain/entities/receipt_format.dart';
import '../../domain/repositories/consignment_receipt_files.dart';

class PdfConsignmentReceiptFiles implements ConsignmentReceiptFiles {
  final PrinterRepository printer;
  const PdfConsignmentReceiptFiles(this.printer);

  @override
  Future<void> printBluetooth(ConsignmentReceipt receipt) async {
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
        ...ThermalReceipt.encode(receipt, paperWidth: paper, init: false),
      ];
    } catch (_) {
      payload = ThermalReceipt.encode(receipt, paperWidth: paper);
    }
    await printer.write(payload);
  }

  String _filename(ConsignmentReceipt receipt) {
    final id = receipt.detail.documentNo.replaceAll(
      RegExp(r'[^A-Za-z0-9_-]'),
      '_',
    );
    return 'Bukti-Penitipan-$id.pdf';
  }

  @override
  Future<bool> save(ConsignmentReceipt receipt) async {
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
  Future<void> share(ConsignmentReceipt receipt) async {
    final bytes = await _generate(receipt);
    await Printing.sharePdf(bytes: bytes, filename: _filename(receipt));
  }

  @override
  Future<void> print(ConsignmentReceipt receipt) async {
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

  Future<Uint8List> _generate(ConsignmentReceipt receipt) async {
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/receipt_fonts/NotoSans-Regular.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/receipt_fonts/NotoSans-Bold.ttf'),
    );
    final detail = receipt.detail;
    final expiries = detail.items
        .map((item) => ReceiptFormat.date(item.expiryDate))
        .toSet();
    final pdf = pw.Document();
    final normalStyle = pw.TextStyle(font: regular, fontSize: 9);
    final boldStyle = pw.TextStyle(font: bold, fontSize: 9);
    pw.Widget rule() => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 6),
      child: pw.Divider(thickness: 0.6, height: 1),
    );
    pw.Widget info(String label, String value) => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(width: 49, child: pw.Text(label, style: normalStyle)),
          pw.Text(': ', style: normalStyle),
          pw.Expanded(child: pw.Text(value, style: normalStyle)),
        ],
      ),
    );
    pw.Widget row(List<String> values, {bool heading = false}) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < values.length; i++)
            pw.Expanded(
              flex: [40, 13, 23, 24][i],
              child: pw.Text(
                values[i],
                textAlign: i == 0 ? pw.TextAlign.left : pw.TextAlign.right,
                style: heading ? boldStyle : normalStyle,
              ),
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
              'Bukti Penitipan Barang',
              style: pw.TextStyle(font: bold, fontSize: 11),
            ),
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
              pw.Text(
                'Kedaluwarsa: ${ReceiptFormat.date(item.expiryDate)}',
                style: normalStyle,
              ),
            rule(),
          ],
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text('Total Nilai Penitipan', style: boldStyle),
              ),
              pw.Text(ReceiptFormat.money(detail.totalValue), style: boldStyle),
            ],
          ),
          rule(),
          if (expiries.length == 1) info('Kedaluwarsa', expiries.first),
          if (detail.notes?.trim().isNotEmpty == true)
            info('Catatan', detail.notes!.trim()),
          rule(),
          pw.Center(
            child: pw.Text(
              receipt.footer?.isNotEmpty == true
                  ? receipt.footer!
                  : 'Barang ini dititipkan di toko dengan sistem konsinyasi.',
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
