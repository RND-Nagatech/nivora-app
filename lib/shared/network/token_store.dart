import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../errors/app_failure.dart';

class SessionTokens {
  final String accessToken;
  final String refreshToken;
  const SessionTokens({required this.accessToken, required this.refreshToken});
}

abstract interface class TokenStore {
  int get generation;
  bool get persistsSession;
  Future<SessionTokens?> readTokens();
  Future<String?> readAccessToken();
  Future<void> save(SessionTokens tokens, {bool persist = true});
  Future<void> renew(
    SessionTokens tokens, {
    required int expectedGeneration,
    required String expectedRefreshToken,
  });
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  final FlutterSecureStorage _storage;
  static const _key = 'nivora.session.v1';
  int _generation = 0;
  bool _persistsSession = true;
  SessionTokens? _memory;
  Future<void> _pending = Future<void>.value();
  SecureTokenStore(this._storage);
  @override
  int get generation => _generation;
  @override
  bool get persistsSession => _persistsSession;
  Future<T> _serialize<T>(Future<T> Function() action) {
    final next = _pending.then((_) => action());
    _pending = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next.timeout(const Duration(seconds: 5));
  }

  @override
  Future<SessionTokens?> readTokens() => _serialize(() async {
    if (!_persistsSession) return _memory;
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw);
      if (data is Map &&
          data['accessToken'] is String &&
          (data['accessToken'] as String).isNotEmpty &&
          data['refreshToken'] is String &&
          (data['refreshToken'] as String).isNotEmpty) {
        return _memory = SessionTokens(
          accessToken: data['accessToken'] as String,
          refreshToken: data['refreshToken'] as String,
        );
      }
    } on FormatException {
      /* Invalid cache is not a valid session. */
    }
    await _storage.delete(key: _key);
    _memory = null;
    return null;
  });
  @override
  Future<String?> readAccessToken() async => (await readTokens())?.accessToken;
  @override
  Future<void> save(SessionTokens tokens, {bool persist = true}) {
    if (tokens.accessToken.isEmpty || tokens.refreshToken.isEmpty) {
      throw const AppFailure(
        'Credential sesi tidak valid.',
        code: 'UNAUTHENTICATED',
      );
    }
    _generation++;
    return _serialize(() async {
      try {
        if (persist) {
          await _storage.write(
            key: _key,
            value: jsonEncode({
              'accessToken': tokens.accessToken,
              'refreshToken': tokens.refreshToken,
            }),
          );
        } else {
          await _storage.delete(key: _key);
        }
        _memory = tokens;
        _persistsSession = persist;
      } catch (_) {
        _memory = null;
        throw const AppFailure(
          'Sesi tidak dapat disimpan. Silakan coba kembali.',
          code: 'SESSION_STORAGE_ERROR',
        );
      }
    });
  }

  @override
  Future<void> clear() {
    _generation++;
    return _serialize(() async {
      await _storage.delete(key: _key);
      _memory = null;
      _persistsSession = false;
    });
  }

  // A rotation keeps the account identity and the original persistence choice.
  // Check inside the write queue so a logout or new login always wins.
  @override
  Future<void> renew(
    SessionTokens tokens, {
    required int expectedGeneration,
    required String expectedRefreshToken,
  }) => _serialize(() async {
    if (_generation != expectedGeneration ||
        _memory?.refreshToken != expectedRefreshToken) {
      throw const AppFailure('Sesi akun berubah.', code: 'SESSION_CHANGED');
    }
    if (_persistsSession) {
      await _storage.write(
        key: _key,
        value: jsonEncode({
          'accessToken': tokens.accessToken,
          'refreshToken': tokens.refreshToken,
        }),
      );
    }
    _memory = tokens;
  });
}
