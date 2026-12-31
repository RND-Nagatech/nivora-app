import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Identitas instalasi yang stabil untuk penegakan batas perangkat di server.
/// Dihasilkan sekali (UUID v4) dan disimpan di OS secure storage; hanya
/// berubah bila OS menghapus keychain (reinstall penuh), bukan saat app
/// dibuka ulang — sehingga login ulang di HP yang sama memakai slot yang sama.
class InstallationIdSource {
  final FlutterSecureStorage _storage;
  static const _key = 'nivora.installation.v1';
  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );
  InstallationIdSource(this._storage);

  Future<String> read() async {
    try {
      final existing = await _storage.read(key: _key);
      if (existing != null && _uuid.hasMatch(existing)) return existing;
      final generated = _generate();
      await _storage.write(key: _key, value: generated);
      return generated;
    } catch (_) {
      // Storage gagal: id sementara tetap membatasi slot untuk sesi ini.
      return _generate();
    }
  }

  String _generate() {
    final random = Random.secure();
    String hex(int length) => List.generate(
      length,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
    final variant = (8 + random.nextInt(4)).toRadixString(16);
    return '${hex(8)}-${hex(4)}-4${hex(3)}-$variant${hex(3)}-${hex(12)}';
  }
}
