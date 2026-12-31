import 'dart:typed_data';

import 'escpos_logo.dart';

enum ThermalSendResult { withLogo, textOnly, logoUnavailable }

/// Builds one stream with a single initialization before the image and text.
Future<({List<int> bytes, ThermalSendResult result})> thermalPayload({
  required Uint8List? logo,
  required List<int> Function() text,
  bool textOnly = false,
}) async {
  List<int> raster = const [];
  var result = ThermalSendResult.textOnly;
  if (logo != null && !textOnly) {
    try {
      raster = await escPosLogo(logo);
      result = ThermalSendResult.withLogo;
    } catch (_) {
      result = ThermalSendResult.logoUnavailable;
    }
  }
  return (
    bytes: [
      27,
      64,
      // Center the raster on the paper, then restore left alignment for text.
      if (raster.isNotEmpty) ...[
        27, 97, 1,
        ...raster,
        27, 74, 4, // Feed a small gap after the image.
        27, 97, 0,
      ],
      ...text(),
    ],
    result: result,
  );
}

String thermalSendMessage(ThermalSendResult result) => switch (result) {
  ThermalSendResult.withLogo =>
    'Data struk dan logo dikirim. Periksa hasil pada printer.',
  ThermalSendResult.textOnly =>
    'Data teks dikirim. Periksa hasil pada printer.',
  ThermalSendResult.logoUnavailable =>
    'Logo tidak dapat diproses. Data teks dikirim ke printer.',
};
