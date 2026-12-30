import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/features/login/data/datasources/login_local_source.dart';
import 'package:nivora/features/login/data/datasources/login_remote_source.dart';
import 'package:nivora/features/login/data/models/remembered_login_model.dart';
import 'package:nivora/features/login/data/repositories/login_repository_impl.dart';
import 'package:nivora/features/login/domain/value_objects/login_input.dart';
import 'package:nivora/shared/errors/app_failure.dart';
import 'package:nivora/shared/network/token_store.dart';

final json = <String, Object>{
  'user': {'_id': 'USR-000001', 'name': 'Owner', 'email': 'owner@example.test'},
  'accessToken': List.filled(43, 'a').join(),
  'refreshToken': List.filled(43, 'b').join(),
  'accessExpiresAt': '2030-01-01T00:15:00Z',
  'expiresAt': '2030-01-31T00:00:00Z',
};

class Local implements LoginLocalSource {
  bool cleared = false;
  String? identifier;
  String? password;
  @override
  Future<RememberedLoginModel?> read() async => identifier == null
      ? null
      : RememberedLoginModel(identifier!, password: password);
  @override
  Future<void> save(String identifier, String password) async {
    this.identifier = identifier;
    this.password = password;
  }

  @override
  Future<void> clear() async {
    cleared = true;
    identifier = null;
    password = null;
  }

  @override
  Future<void> clearPassword() async => password = null;
}

class Tokens implements TokenStore {
  @override
  int generation = 0;
  @override
  bool persistsSession = true;
  SessionTokens? value;
  @override
  Future<SessionTokens?> readTokens() async => value;
  @override
  Future<String?> readAccessToken() async => value?.accessToken;
  @override
  Future<void> save(SessionTokens tokens, {bool persist = true}) async {
    generation++;
    value = tokens;
    persistsSession = persist;
  }

  @override
  Future<void> clear() async {
    generation++;
    value = null;
  }

  @override
  Future<void> renew(
    SessionTokens tokens, {
    required int expectedGeneration,
    required String expectedRefreshToken,
  }) async {
    if (generation != expectedGeneration ||
        value?.refreshToken != expectedRefreshToken) {
      throw const AppFailure('Sesi berubah.', code: 'SESSION_CHANGED');
    }
    value = tokens;
  }
}

class Remote implements LoginRemoteSource {
  int refreshes = 0;
  bool expired = false;
  bool refreshRejected = false;
  Object? response = json;
  @override
  Future<Object?> login({
    required String identifier,
    required String password,
    required bool rememberMe,
  }) async => response;
  @override
  Future<Object?> me() async {
    if (expired) {
      throw const AppFailure('Sesi berakhir.', code: 'UNAUTHENTICATED');
    }
    return json;
  }

  @override
  Future<Object?> refresh(String token) async {
    refreshes++;
    if (refreshRejected) {
      throw const AppFailure('Sesi berakhir.', code: 'UNAUTHENTICATED');
    }
    return json;
  }

  @override
  Future<void> logout(String token) async {}
}

void main() {
  test(
    'remember off stores tokens in memory and clears saved credentials',
    () async {
      final tokens = Tokens();
      final local = Local()
        ..identifier = 'previous@example.test'
        ..password = 'previous-password';
      final repository = LoginRepositoryImpl(Remote(), local, tokens);
      final entry = await repository.login(
        const LoginInput(
          identifier: 'owner@example.test',
          password: 'password',
          rememberMe: false,
        ),
      );
      expect(entry.user.id, 'USR-000001');
      expect(tokens.persistsSession, false);
      expect(local.cleared, true);
      expect(await repository.readRememberedLogin(), isNull);
    },
  );
  test('remember on refills both fields after logout', () async {
    final local = Local();
    final repository = LoginRepositoryImpl(Remote(), local, Tokens());
    await repository.login(
      const LoginInput(
        identifier: 'owner@example.test',
        password: 'current-password',
        rememberMe: true,
      ),
    );
    await repository.logout();
    final remembered = await repository.readRememberedLogin();
    expect(remembered?.identifier, 'owner@example.test');
    expect(remembered?.password, 'current-password');
    await repository.forgetRememberedPassword();
    expect(
      (await repository.readRememberedLogin())?.identifier,
      'owner@example.test',
    );
    expect((await repository.readRememberedLogin())?.password, isNull);
  });
  test(
    'opening login again clears the old session but keeps remembered fields',
    () async {
      final tokens = Tokens()
        ..value = const SessionTokens(
          accessToken: 'old-access',
          refreshToken: 'old-refresh',
        );
      final local = Local()
        ..identifier = 'owner@example.test'
        ..password = 'remembered-password';
      final repository = LoginRepositoryImpl(Remote(), local, tokens);

      await repository.prepareForLogin();

      expect(tokens.value, isNull);
      final remembered = await repository.readRememberedLogin();
      expect(remembered?.identifier, 'owner@example.test');
      expect(remembered?.password, 'remembered-password');
    },
  );
  test('legacy saved identifier remains readable without a password', () {
    final model = RememberedLoginModel.fromJson({
      'identifier': 'owner@example.test',
    });
    expect(model?.toEntity().identifier, 'owner@example.test');
    expect(model?.toEntity().password, isNull);
  });
  test('malformed success cannot save tokens or grant home access', () async {
    final tokens = Tokens();
    final repository = LoginRepositoryImpl(
      Remote()..response = {'user': {}},
      Local(),
      tokens,
    );
    await expectLater(
      repository.login(
        const LoginInput(
          identifier: 'owner@example.test',
          password: 'password',
          rememberMe: true,
        ),
      ),
      throwsA(isA<AppFailure>()),
    );
    expect(tokens.value, isNull);
  });
  test(
    'restore verifies the server and refreshes once when access expired',
    () async {
      final tokens = Tokens()
        ..value = const SessionTokens(
          accessToken: 'old',
          refreshToken: 'refresh',
        );
      final remote = Remote()..expired = true;
      final repository = LoginRepositoryImpl(remote, Local(), tokens);
      expect((await repository.restore())?.user.id, 'USR-000001');
      expect(remote.refreshes, 1);
      expect(tokens.value?.accessToken, json['accessToken']);
    },
  );
  test(
    'expired refresh clears stored session instead of entering home',
    () async {
      final tokens = Tokens()
        ..value = const SessionTokens(
          accessToken: 'old',
          refreshToken: 'refresh',
        );
      final remote = Remote()
        ..expired = true
        ..refreshRejected = true;
      final repository = LoginRepositoryImpl(remote, Local(), tokens);
      expect(await repository.restore(), isNull);
      expect(tokens.value, isNull);
    },
  );
}
