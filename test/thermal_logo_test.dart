import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/features/printer/domain/escpos_logo.dart';
import 'package:nivora/features/printer/domain/thermal_payload.dart';
import 'package:nivora/features/printer/domain/printer_repository.dart';
import 'package:nivora/features/penitipan/data/services/pdf_consignment_receipt_files.dart';
import 'package:nivora/features/penitipan/domain/entities/consignment.dart';
import 'package:nivora/features/inspections/data/services/pdf_inspection_receipt_files.dart';
import 'package:nivora/features/inspections/domain/inspection.dart';

class _Printer implements PrinterRepository {
  List<int> bytes = [];
  @override
  PrinterDevice? get connected =>
      const PrinterDevice('test', 'Test', PrinterTransport.ble);
  @override
  Future<bool> requestPermissions() async => true;
  @override
  Future<int> paperWidth() async => 58;
  @override
  Future<void> write(List<int> bytes) async => this.bytes = bytes;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final width in [9, 96]) {
    test('raster $width pixels uses byte width and white transparency', () {
      final pixels = Uint8List(width * 2 * 4);
      // First pixel opaque black, remaining pixels transparent.
      pixels[3] = 255;
      final raster = encodeEscPosRaster(pixels, width, 2);
      final rowBytes = raster[4] + 256 * raster[5];
      final height = raster[6] + 256 * raster[7];
      expect(rowBytes, (width + 7) ~/ 8);
      expect(raster.length - 8, rowBytes * height);
      expect(raster[8], 0x80);
      expect(raster.skip(9).every((byte) => byte == 0), isTrue);
    });
  }

  test(
    'saturated light colors print black and pale backgrounds stay white',
    () {
      final pixels = Uint8List.fromList([
        160, 255, 0, 255, // lime
        0, 220, 80, 255, // green
        225, 245, 230, 255, // pale background
        0, 0, 0, 0, // transparent
        255, 255, 255, 255, // white
      ]);
      final raster = encodeEscPosRaster(pixels, 5, 1);
      expect(raster[8], 0xC0);
    },
  );

  test('logo follows init once and precedes text in both receipts', () async {
    final logo = await File(
      'assets/03_flutter_assets/branding/nivora_mark.png',
    ).readAsBytes();
    final date = DateTime(2026, 1, 1);
    final detail = ConsignmentDetail(
      id: '1',
      documentNo: 'PTP',
      storeId: '2',
      storeName: 'Toko',
      status: 'confirmed',
      consignmentDate: date,
      items: [],
    );
    final printer = _Printer();
    final consignment = PdfConsignmentReceiptFiles(printer);
    final inspection = PdfInspectionReceiptFiles(printer);
    for (final withLogo in [true, false]) {
      final image = withLogo ? logo : null;
      for (final isInspection in [false, true]) {
        final result = isInspection
            ? await inspection.printBluetooth(
                InspectionReceipt(
                  businessName: 'Usaha',
                  documentNo: 'CEK',
                  storeName: 'Toko',
                  inspectionDate: date,
                  items: [],
                  totalBill: 0,
                  logo: image,
                ),
              )
            : await consignment.printBluetooth(
                ConsignmentReceipt(
                  businessName: 'Usaha',
                  detail: detail,
                  logo: image,
                ),
              );
        final bytes = printer.bytes;
        expect(bytes.take(2), [27, 64]);
        expect(
          result,
          withLogo ? ThermalSendResult.withLogo : ThermalSendResult.textOnly,
        );
        if (withLogo) {
          expect(bytes.sublist(2, 5), [27, 97, 1]);
          expect(bytes.sublist(5, 9), [29, 118, 48, 0]);
          final row = bytes[9] + 256 * bytes[10];
          final height = bytes[11] + 256 * bytes[12];
          final end = 13 + row * height;
          expect(bytes.sublist(end, end + 6), [27, 74, 4, 27, 97, 0]);
        } else {
          expect(bytes.sublist(2, 4), isNot([29, 118]));
        }
      }
    }
    expect(
      await consignment.printBluetooth(
        ConsignmentReceipt(
          businessName: 'Usaha',
          detail: detail,
          logo: Uint8List.fromList([1, 2]),
        ),
      ),
      ThermalSendResult.logoUnavailable,
    );
    expect(
      await consignment.printBluetooth(
        ConsignmentReceipt(businessName: 'Usaha', detail: detail, logo: logo),
        textOnly: true,
      ),
      ThermalSendResult.textOnly,
    );
  });
}
