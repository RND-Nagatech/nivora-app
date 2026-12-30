import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/shared/errors/app_failure.dart';
import 'package:nivora/shared/network/token_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = FlutterSecureStorage();
  const old = SessionTokens(accessToken: 'old', refreshToken: 'old-refresh');
  const fresh = SessionTokens(accessToken: 'new', refreshToken: 'new-refresh');
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  for (final persist in [true, false]) {
    test(
      'renew preserves persistence=$persist and account generation',
      () async {
        final store = SecureTokenStore(storage);
        await store.save(old, persist: persist);
        final generation = store.generation;
        await store.renew(
          fresh,
          expectedGeneration: generation,
          expectedRefreshToken: old.refreshToken,
        );
        expect((await store.readTokens())?.accessToken, fresh.accessToken);
        expect(store.generation, generation);
        expect(store.persistsSession, persist);
        final restarted = SecureTokenStore(storage);
        expect(
          (await restarted.readTokens())?.accessToken,
          persist ? fresh.accessToken : null,
        );
      },
    );
  }

  test(
    'logout rejects an abandoned rotation without restoring credentials',
    () async {
      final store = SecureTokenStore(storage);
      await store.save(old);
      final generation = store.generation;
      final cleared = store.clear();
      await expectLater(
        store.renew(
          fresh,
          expectedGeneration: generation,
          expectedRefreshToken: old.refreshToken,
        ),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
        ),
      );
      await cleared;
      expect(await store.readTokens(), null);
    },
  );
}
