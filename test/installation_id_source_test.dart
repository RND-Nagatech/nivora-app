import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/features/login/data/datasources/installation_id_source.dart';

final uuidPattern = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

class MemoryStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> values = {};
  bool fail = false;
  @override
  Future<String?> read({
    required String key,
    AndroidOptions? aOptions,
    AppleOptions? iOptions,
    LinuxOptions? lOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
  }) async {
    if (fail) throw Exception('storage unavailable');
    return values[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AndroidOptions? aOptions,
    AppleOptions? iOptions,
    LinuxOptions? lOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
  }) async {
    if (fail) throw Exception('storage unavailable');
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }
}

void main() {
  test(
    'installation id is generated once and reused across restarts',
    () async {
      final storage = MemoryStorage();
      final source = InstallationIdSource(storage);
      final first = await source.read();
      final second = await source.read();
      expect(first, second);
      expect(uuidPattern.hasMatch(first), true);
    },
  );
  test('two installations produce different ids (two phones)', () async {
    final a = InstallationIdSource(MemoryStorage());
    final b = InstallationIdSource(MemoryStorage());
    expect(await a.read(), isNot(await b.read()));
  });
  test(
    'identity survives until the OS clears storage, then regenerates',
    () async {
      final storage = MemoryStorage();
      final source = InstallationIdSource(storage);
      final first = await source.read();
      storage.values.clear(); // reinstall penuh / keychain dihapus
      final second = await source.read();
      expect(second, isNot(first));
      expect(uuidPattern.hasMatch(second), true);
      expect(await source.read(), second);
    },
  );
  test('storage failure still returns a usable id for this session', () async {
    final storage = MemoryStorage()..fail = true;
    final source = InstallationIdSource(storage);
    final id = await source.read();
    expect(uuidPattern.hasMatch(id), true);
  });
}
