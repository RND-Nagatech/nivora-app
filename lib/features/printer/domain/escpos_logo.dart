import 'dart:typed_data';
import 'dart:ui' as ui;

/// Raster logo menjadi bit image ESC/POS (perintah GS v 0) hitam-putih.
/// Ukuran dibatasi agar kiriman pendek dan kompatibel dengan buffer printer
/// BLE kecil. Dukungan printer fisik perlu diverifikasi melalui device QA.
Future<List<int>> escPosLogo(Uint8List bytes, {int maxWidth = 96}) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final source = frame.image;
  final width = source.width.clamp(1, maxWidth);
  final height = ((source.height * width) / source.width).round().clamp(1, 96);
  final image = await _resize(source, width, height);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final pixels = byteData!.buffer.asUint8List();
  final rowBytes = (width + 7) ~/ 8;
  final out = <int>[
    0x1d,
    0x76,
    0x30,
    0x00,
    width & 0xff,
    width >> 8,
    height & 0xff,
    height >> 8,
  ];
  for (var y = 0; y < height; y++) {
    final bits = List<int>.filled(width, 0);
    for (var x = 0; x < width; x++) {
      final offset = (y * width + x) * 4;
      final r = pixels[offset];
      final g = pixels[offset + 1];
      final b = pixels[offset + 2];
      final a = pixels[offset + 3];
      final luminance = (0.299 * r + 0.587 * g + 0.114 * b) * (a / 255);
      if (luminance < 128) bits[x] = 1;
    }
    for (var x = 0; x < rowBytes; x++) {
      var value = 0;
      for (var bit = 0; bit < 8; bit++) {
        final index = x * 8 + bit;
        if (index < width && bits[index] == 1) value |= 1 << (7 - bit);
      }
      out.add(value);
    }
  }
  image.dispose();
  source.dispose();
  return out;
}

Future<ui.Image> _resize(ui.Image source, int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final paint = ui.Paint()..filterQuality = ui.FilterQuality.medium;
  canvas.drawImageRect(
    source,
    ui.Rect.fromLTWH(0, 0, source.width.toDouble(), source.height.toDouble()),
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    paint,
  );
  final picture = recorder.endRecording();
  return picture.toImage(width, height);
}
