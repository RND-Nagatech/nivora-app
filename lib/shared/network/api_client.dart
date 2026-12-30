import 'package:dio/dio.dart';
import '../../utils/constants.dart';
import '../errors/app_failure.dart';
import 'api_config.dart';
import 'token_store.dart';

class ApiClient {
  final Dio _dio;
  final ApiConfig _config;
  final TokenStore _tokens;
  ApiClient(this._dio, this._config, this._tokens);
  Future<void>? _refreshing;
  int? _refreshGeneration;

  void _checkSession(int generation) {
    if (_tokens.generation != generation) {
      throw const AppFailure(
        'Sesi akun berubah. Silakan ulangi dari akun aktif.',
        code: 'SESSION_CHANGED',
      );
    }
  }

  Future<void> _refreshAccess(int generation, String rejectedAccess) async {
    final current = await _tokens.readTokens();
    _checkSession(generation);
    if (current == null) {
      throw const AppFailure('Silakan masuk kembali.', code: 'UNAUTHENTICATED');
    }
    if (current.accessToken != rejectedAccess) return;
    if (_refreshing != null && _refreshGeneration == generation) {
      return _refreshing!;
    }
    final pending = _rotate(current, generation);
    _refreshing = pending;
    _refreshGeneration = generation;
    try {
      await pending;
    } finally {
      if (identical(_refreshing, pending)) {
        _refreshing = null;
        _refreshGeneration = null;
      }
    }
  }

  Future<void> _rotate(SessionTokens current, int generation) async {
    final response = await _dio.post<Object?>(
      '${_config.baseUrl}${ApiConstants.refresh}',
      data: {'refreshToken': current.refreshToken},
    );
    final body = response.data;
    final session = body is Map ? body['data'] : null;
    final pattern = RegExp(r'^[A-Za-z0-9_-]{43}$');
    if (session is! Map ||
        session['accessToken'] is! String ||
        session['refreshToken'] is! String ||
        !pattern.hasMatch(session['accessToken'] as String) ||
        !pattern.hasMatch(session['refreshToken'] as String)) {
      throw const AppFailure(
        'Format sesi tidak sesuai.',
        code: 'INVALID_RESPONSE',
      );
    }
    try {
      _checkSession(generation);
      await _tokens.renew(
        SessionTokens(
          accessToken: session['accessToken'] as String,
          refreshToken: session['refreshToken'] as String,
        ),
        expectedGeneration: generation,
        expectedRefreshToken: current.refreshToken,
      );
      _checkSession(generation);
    } catch (_) {
      // Revoke a rotation abandoned by logout/account switch or storage failure.
      try {
        await _dio.post<Object?>(
          '${_config.baseUrl}${ApiConstants.logout}',
          data: {'refreshToken': session['refreshToken']},
        );
      } catch (_) {
        // Server expiry is the fallback when cleanup cannot reach the API.
      }
      rethrow;
    }
  }

  Future<Response<Object?>> _send(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? query,
    required bool authenticated,
    required int generation,
    String? idempotencyKey,
    ResponseType? responseType,
  }) async {
    Future<Response<Object?>> send(String? access) => _dio.request<Object?>(
      '${_config.baseUrl}$path',
      data: data is FormData ? data.clone() : data,
      queryParameters: query,
      options: Options(
        method: method,
        responseType: responseType,
        headers: {
          if (access != null) 'Authorization': 'Bearer $access',
          'Idempotency-Key': ?idempotencyKey,
        },
      ),
    );
    String? access;
    if (authenticated) {
      access = await _tokens.readAccessToken();
      _checkSession(generation);
      if (access == null) {
        throw const AppFailure(
          'Silakan masuk terlebih dahulu.',
          code: 'UNAUTHENTICATED',
        );
      }
    }
    try {
      return await send(access);
    } on DioException catch (error) {
      if (!authenticated || error.response?.statusCode != 401) rethrow;
      _checkSession(generation);
      await _refreshAccess(generation, access!);
      final renewed = await _tokens.readAccessToken();
      _checkSession(generation);
      // Only an authenticated 401 is replayed, once, after the server guard.
      return send(renewed);
    }
  }

  Future<Object?> request(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? query,
    bool authenticated = true,
    String? idempotencyKey,
  }) async {
    if (!['GET', 'POST', 'PUT', 'PATCH', 'DELETE'].contains(method) ||
        !path.startsWith('/') ||
        path.startsWith('//') ||
        path.contains('?') ||
        path.contains('#')) {
      throw const AppFailure(
        'Path atau method request tidak valid.',
        code: 'REQUEST_INVALID',
      );
    }
    final generation = _tokens.generation;
    void checkSession() {
      if (authenticated && _tokens.generation != generation) {
        throw const AppFailure(
          'Sesi akun berubah. Silakan ulangi dari akun aktif.',
          code: 'SESSION_CHANGED',
        );
      }
    }

    if (idempotencyKey != null) {
      if (!RegExp(r'^[A-Za-z0-9_.:-]{1,128}$').hasMatch(idempotencyKey)) {
        throw const AppFailure(
          'Kunci operasi tidak valid.',
          code: 'REQUEST_INVALID',
        );
      }
    }
    try {
      final response = await _send(
        method,
        path,
        data: data,
        query: query,
        authenticated: authenticated,
        generation: generation,
        idempotencyKey: idempotencyKey,
      );
      checkSession();
      if (response.statusCode == 204) return null;
      final body = response.data;
      if (body is! Map || !body.containsKey('data')) {
        throw const AppFailure(
          'Format respons layanan tidak sesuai.',
          code: 'INVALID_RESPONSE',
        );
      }
      return body['data'];
    } on DioException catch (error) {
      checkSession();
      final body = error.response?.data;
      final failure = body is Map ? body['error'] : null;
      if (failure is Map) {
        final raw = failure['message'];
        final message = raw is String
            ? raw
            : raw is List && raw.every((x) => x is String)
            ? raw.join('\n')
            : null;
        if (message != null && message.isNotEmpty) {
          throw AppFailure(
            message,
            code: failure['code'] is String
                ? failure['code'] as String
                : 'HTTP_ERROR',
            requestId: failure['requestId'] is String
                ? failure['requestId'] as String
                : null,
          );
        }
      }
      final timeout = [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ].contains(error.type);
      throw AppFailure(
        timeout
            ? 'Waktu koneksi habis. Silakan coba kembali.'
            : error.response == null
            ? 'Layanan tidak dapat dihubungi. Periksa koneksi Anda.'
            : 'Permintaan belum berhasil diproses.',
        code: timeout
            ? 'TIMEOUT'
            : error.response == null
            ? 'NETWORK_ERROR'
            : 'HTTP_ERROR',
      );
    }
  }

  Future<Object?> get(
    String path, {
    Map<String, dynamic>? query,
    bool authenticated = true,
  }) => request('GET', path, query: query, authenticated: authenticated);
  Future<Object?> post(
    String path, {
    Object? data,
    bool authenticated = true,
    String? idempotencyKey,
  }) => request(
    'POST',
    path,
    data: data,
    authenticated: authenticated,
    idempotencyKey: idempotencyKey,
  );
  Future<Object?> put(
    String path, {
    Object? data,
    bool authenticated = true,
    String? idempotencyKey,
  }) => request(
    'PUT',
    path,
    data: data,
    authenticated: authenticated,
    idempotencyKey: idempotencyKey,
  );
  Future<Object?> patch(
    String path, {
    Object? data,
    bool authenticated = true,
    String? idempotencyKey,
  }) => request(
    'PATCH',
    path,
    data: data,
    authenticated: authenticated,
    idempotencyKey: idempotencyKey,
  );
  Future<Object?> delete(
    String path, {
    Object? data,
    bool authenticated = true,
    String? idempotencyKey,
  }) => request(
    'DELETE',
    path,
    data: data,
    authenticated: authenticated,
    idempotencyKey: idempotencyKey,
  );

  Future<List<int>> getBytes(String path) async {
    if (!path.startsWith('/') ||
        path.startsWith('//') ||
        path.contains('?') ||
        path.contains('#')) {
      throw const AppFailure('Path foto tidak valid.', code: 'REQUEST_INVALID');
    }
    final generation = _tokens.generation;
    try {
      final response = await _send(
        'GET',
        path,
        authenticated: true,
        generation: generation,
        responseType: ResponseType.bytes,
      );
      _checkSession(generation);
      if (response.data is! List<int>) {
        throw const AppFailure(
          'Format foto tidak sesuai.',
          code: 'INVALID_RESPONSE',
        );
      }
      return response.data as List<int>;
    } on DioException {
      _checkSession(generation);
      throw const AppFailure(
        'Foto produk belum dapat dimuat.',
        code: 'PHOTO_UNAVAILABLE',
      );
    }
  }
}
