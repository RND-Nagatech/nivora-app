import 'dart:typed_data';
import 'dart:ui' as ui;

/// Raster logo menjadi bit image ESC/POS (perintah GS v 0) hitam-putih.
/// Ukuran dibatasi agar kiriman pendek dan kompatibel dengan buffer printer
/// BLE kecil. Dukungan printer fisik perlu diverifikasi melalui device QA.
Future<List<int>> escPosLogo(Uint8List bytes, {int maxWidth = 96}) async {
  if (maxWidth < 1) throw ArgumentError.value(maxWidth, 'maxWidth');
  final codec = await ui.instantiateImageCodec(bytes);
  late final ui.Image source;
  try {
    source = (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
  final scale = (maxWidth / source.width).clamp(0.0, 1.0);
  final heightScale = (96 / source.height).clamp(0.0, 1.0);
  final factor = scale < heightScale ? scale : heightScale;
  final width = (source.width * factor).round().clamp(1, maxWidth);
  final height = (source.height * factor).round().clamp(1, 96);
  try {
    final image = await _resize(source, width, height);
    try {
      final data = await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      if (data == null) throw StateError('Logo tidak dapat dibaca.');
      return _trimBlankRows(
        encodeEscPosRaster(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          width,
          height,
        ),
      );
    } finally {
      image.dispose();
    }
  } finally {
    source.dispose();
  }
}

/// Remove white rows around the artwork so the name can sit close to it.
List<int> _trimBlankRows(List<int> raster) {
  final rowBytes = raster[4] + 256 * raster[5];
  final height = raster[6] + 256 * raster[7];
  bool hasInk(int row) =>
      raster.skip(8 + row * rowBytes).take(rowBytes).any((byte) => byte != 0);
  var first = 0;
  var last = height - 1;
  while (first <= last && !hasInk(first)) {
    first++;
  }
  if (first > last) throw StateError('Logo tidak memiliki area cetak.');
  while (!hasInk(last)) {
    last--;
  }
  final croppedHeight = last - first + 1;
  return [
    ...raster.take(6),
    croppedHeight & 0xff,
    croppedHeight >> 8,
    ...raster.getRange(8 + first * rowBytes, 8 + (last + 1) * rowBytes),
  ];
}

/// Encodes straight RGBA pixels. GS v 0 measures horizontal size in bytes.
List<int> encodeEscPosRaster(Uint8List pixels, int width, int height) {
  if (width < 1 ||
      width > 65535 * 8 ||
      height < 1 ||
      height > 65535 ||
      pixels.length != width * height * 4) {
    throw ArgumentError('Invalid raster dimensions or pixel buffer.');
  }
  final rowBytes = (width + 7) ~/ 8;
  final out = <int>[
    0x1d,
    0x76,
    0x30,
    0x00,
    rowBytes & 0xff,
    rowBytes >> 8,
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
      // Composite onto white first. Preserve saturated colors such as lime
      // green as black ink, while keeping near-white backgrounds unprinted.
      final alpha = a / 255;
      final red = r * alpha + 255 * (1 - alpha);
      final green = g * alpha + 255 * (1 - alpha);
      final blue = b * alpha + 255 * (1 - alpha);
      final darkest = [red, green, blue].reduce((a, b) => a < b ? a : b);
      final lightest = [red, green, blue].reduce((a, b) => a > b ? a : b);
      final luminance = 0.299 * red + 0.587 * green + 0.114 * blue;
      if (luminance < 160 || (lightest - darkest >= 45 && darkest < 170)) {
        bits[x] = 1;
      }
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
  try {
    return await picture.toImage(width, height);
  } finally {
    picture.dispose();
  }
}
