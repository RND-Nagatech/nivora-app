import 'dart:async';
import '../../../../shared/errors/app_failure.dart';
import '../../../../shared/network/token_store.dart';
import '../../domain/entities/login_entry.dart';
import '../../domain/repositories/login_repository.dart';
import '../../domain/value_objects/login_input.dart';
import '../datasources/login_local_source.dart';
import '../datasources/login_remote_source.dart';
import '../models/login_session_model.dart';

class LoginRepositoryImpl implements LoginRepository {
  final LoginRemoteSource _remote;
  final LoginLocalSource _local;
  final TokenStore _tokens;
  int _operation = 0;
  LoginRepositoryImpl(this._remote, this._local, this._tokens);

  void _check(int operation) {
    if (operation != _operation) {
      throw const AppFailure(
        'Sesi akun berubah. Silakan coba kembali.',
        code: 'SESSION_CHANGED',
      );
    }
  }

  @override
  Future<void> prepareForLogin() async {
    final operation = ++_operation;
    final previous = await _tokens.readTokens();
    _check(operation);
    await _tokens.clear();
    _check(operation);
    if (previous != null) {
      unawaited(_revokePreviousSession(previous.refreshToken));
    }
  }

  Future<void> _revokePreviousSession(String refreshToken) async {
    try {
      await _remote.logout(refreshToken);
    } catch (_) {
      // The local session is already gone; server expiry remains the fallback.
    }
  }

  @override
  Future<LoginEntry> login(LoginInput input) async {
    final operation = ++_operation;
    final model = LoginSessionModel.fromJson(
      await _remote.login(
        identifier: input.identifier,
        password: input.password,
        rememberMe: input.rememberMe,
      ),
    );
    _check(operation);
    try {
      await _tokens.save(model.tokens, persist: input.rememberMe);
      _check(operation);
    } catch (_) {
      try {
        await _remote.logout(model.tokens.refreshToken);
      } catch (_) {
        /* Best effort server cleanup. */
      }
      rethrow;
    }
    String? notice;
    try {
      if (input.rememberMe) {
        await _local.save(input.identifier, input.password);
      } else {
        await _local.clear();
      }
    } catch (_) {
      notice = input.rememberMe
          ? 'Anda sudah masuk, tetapi email atau nomor HP dan password belum tersimpan.'
          : 'Anda sudah masuk, tetapi data login tersimpan belum dapat dihapus.';
    }
    _check(operation);
    return model.toEntity(notice: notice);
  }

  @override
  Future<LoginEntry?> restore() async {
    final operation = ++_operation;
    final tokens = await _tokens.readTokens();
    _check(operation);
    if (tokens == null) return null;
    try {
      return LoginEntry(user: LoginSessionModel.parseUser(await _remote.me()));
    } on AppFailure catch (error) {
      _check(operation);
      if (error.code != 'UNAUTHENTICATED') rethrow;
      try {
        final model = LoginSessionModel.fromJson(
          await _remote.refresh(tokens.refreshToken),
        );
        try {
          _check(operation);
          await _tokens.save(model.tokens, persist: _tokens.persistsSession);
          _check(operation);
        } catch (_) {
          try {
            await _remote.logout(model.tokens.refreshToken);
          } catch (_) {
            /* Revoke an abandoned rotation best effort. */
          }
          rethrow;
        }
        return model.toEntity();
      } on AppFailure catch (refreshError) {
        _check(operation);
        if (refreshError.code != 'UNAUTHENTICATED') rethrow;
        await _tokens.clear();
        return null;
      }
    } finally {
      _check(operation);
    }
  }

  @override
  Future<void> logout() async {
    ++_operation;
    final tokens = await _tokens.readTokens();
    // Keep the user signed in if remote revocation fails; allow retry.
    if (tokens != null) await _remote.logout(tokens.refreshToken);
    await _tokens.clear();
  }

  @override
  Future<void> clearDeletedAccount() async {
    ++_operation;
    await _tokens.clear();
    await _local.clear();
  }

  @override
  Future<RememberedLogin?> readRememberedLogin() async =>
      (await _local.read())?.toEntity();
  @override
  Future<void> forgetRememberedLogin() => _local.clear();
  @override
  Future<void> forgetRememberedPassword() => _local.clearPassword();
}
