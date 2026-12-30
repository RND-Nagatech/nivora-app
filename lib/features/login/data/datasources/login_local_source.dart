import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/remembered_login_model.dart';

/// Stores remembered credentials in OS secure storage, separate from session tokens.
class LoginLocalSource {
  final FlutterSecureStorage _storage;
  static const _key = 'nivora.login.identifier.v1';
  Future<void> _pending = Future<void>.value();
  LoginLocalSource(this._storage);

  Future<T> _serialize<T>(Future<T> Function() action) {
    final next = _pending.then((_) => action());
    _pending = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<RememberedLoginModel?> read() => _serialize(() async {
    final value = await _storage.read(key: _key);
    if (value == null) return null;
    try {
      return RememberedLoginModel.fromJson(jsonDecode(value));
    } on FormatException {
      return null;
    }
  }).timeout(const Duration(seconds: 3));

  Future<void> save(String identifier, String password) => _serialize(
    () => _storage.write(
      key: _key,
      value: jsonEncode(
        RememberedLoginModel(identifier, password: password).toJson(),
      ),
    ),
  ).timeout(const Duration(seconds: 3));

  Future<void> clearPassword() => _serialize(() async {
    final value = await _storage.read(key: _key);
    if (value == null) return;
    RememberedLoginModel? remembered;
    try {
      remembered = RememberedLoginModel.fromJson(jsonDecode(value));
    } on FormatException {
      // Corrupt preferences cannot be used for login.
    }
    if (remembered == null) {
      await _storage.delete(key: _key);
      return;
    }
    await _storage.write(
      key: _key,
      value: jsonEncode(RememberedLoginModel(remembered.identifier).toJson()),
    );
  }).timeout(const Duration(seconds: 3));

  Future<void> clear() => _serialize(
    () => _storage.delete(key: _key),
  ).timeout(const Duration(seconds: 3));
}
