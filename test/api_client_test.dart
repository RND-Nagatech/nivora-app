import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/shared/errors/app_failure.dart';
import 'package:nivora/shared/network/api_client.dart';
import 'package:nivora/shared/network/api_config.dart';
import 'package:nivora/shared/network/token_store.dart';

class FakeTokens implements TokenStore {
  @override
  int generation = 0;
  int reads = 0;
  @override
  bool get persistsSession => true;
  SessionTokens? value = const SessionTokens(
    accessToken: 'test-token',
    refreshToken: 'test-refresh',
  );
  @override
  Future<SessionTokens?> readTokens() async => value;
  @override
  Future<String?> readAccessToken() async {
    reads++;
    return value?.accessToken;
  }

  @override
  Future<void> clear() async {
    generation++;
    value = null;
  }

  @override
  Future<void> save(SessionTokens tokens, {bool persist = true}) async {
    generation++;
    value = tokens;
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

class StubAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions) respond;
  StubAdapter(this.respond);
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => respond(options);
  @override
  void close({bool force = false}) {}
}

ResponseBody response(Object body, [int status = 200]) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
ApiClient client(
  FakeTokens tokens,
  Future<ResponseBody> Function(RequestOptions) handler,
) {
  final dio = Dio()..httpClientAdapter = StubAdapter(handler);
  return ApiClient(
    dio,
    const ApiConfig(
      rawBaseUrl: 'https://api.example.com/api/v1',
      releaseMode: true,
    ),
    tokens,
  );
}

void main() {
  final newAccess = 'a' * 43;
  final newRefresh = 'b' * 43;
  ResponseBody refreshed() => response({
    'data': {'accessToken': newAccess, 'refreshToken': newRefresh},
  });
  ResponseBody expired() => response({
    'error': {'code': 'UNAUTHENTICATED', 'message': 'Silakan masuk kembali.'},
  }, 401);

  test(
    'concurrent expired requests share one refresh and keep operation data',
    () async {
      final tokens = FakeTokens();
      final refreshStarted = Completer<void>();
      final releaseRefresh = Completer<void>();
      var refreshes = 0, expiredRequests = 0, replayed = 0;
      final api = client(tokens, (request) async {
        if (request.path.endsWith('/auth/refresh')) {
          refreshes++;
          expect(request.data, {'refreshToken': 'test-refresh'});
          expect(request.headers.containsKey('Authorization'), false);
          refreshStarted.complete();
          await releaseRefresh.future;
          return refreshed();
        }
        expect(request.headers['Idempotency-Key'], 'inspection-1');
        expect(request.data, {'sold': 6});
        if (request.headers['Authorization'] == 'Bearer test-token') {
          expiredRequests++;
          return expired();
        }
        expect(request.headers['Authorization'], 'Bearer $newAccess');
        replayed++;
        return response({
          'data': {'saved': true},
        });
      });
      final requests = List.generate(
        3,
        (_) => api.post(
          '/inspections',
          data: {'sold': 6},
          idempotencyKey: 'inspection-1',
        ),
      );
      await refreshStarted.future;
      while (expiredRequests < 3) {
        await Future<void>.delayed(Duration.zero);
      }
      releaseRefresh.complete();
      expect(await Future.wait(requests), everyElement({'saved': true}));
      expect(refreshes, 1);
      expect(replayed, 3);
      expect(tokens.generation, 0);
      expect(tokens.value?.refreshToken, newRefresh);
    },
  );

  test(
    'a login switch during refresh cannot overwrite the active account',
    () async {
      final tokens = FakeTokens();
      final started = Completer<void>();
      final release = Completer<void>();
      String? abandonedToken;
      final api = client(tokens, (request) async {
        if (request.path.endsWith('/auth/logout')) {
          abandonedToken = (request.data as Map)['refreshToken'] as String;
          return ResponseBody.fromString('', 204);
        }
        if (!request.path.endsWith('/auth/refresh')) return expired();
        started.complete();
        await release.future;
        return refreshed();
      });
      final result = expectLater(
        api.get('/products'),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
        ),
      );
      await started.future;
      await tokens.save(
        const SessionTokens(
          accessToken: 'other',
          refreshToken: 'other-refresh',
        ),
      );
      release.complete();
      await result;
      expect(tokens.value?.accessToken, 'other');
      expect(abandonedToken, newRefresh);
    },
  );

  test('a repeated 401 after rotation stops after a single replay', () async {
    var refreshes = 0, requests = 0;
    final api = client(FakeTokens(), (request) async {
      if (request.path.endsWith('/auth/refresh')) {
        refreshes++;
        return refreshed();
      }
      requests++;
      return expired();
    });
    await expectLater(
      api.get('/products'),
      throwsA(
        isA<AppFailure>().having((e) => e.code, 'code', 'UNAUTHENTICATED'),
      ),
    );
    expect(refreshes, 1);
    expect(requests, 2);
  });

  test('public 401 and authenticated 403 never refresh or replay', () async {
    var requests = 0;
    final api = client(FakeTokens(), (request) async {
      requests++;
      expect(request.path, isNot(endsWith('/auth/refresh')));
      return request.path.endsWith('/auth/login')
          ? expired()
          : response({
              'error': {'message': 'Dilarang.', 'code': 'FORBIDDEN'},
            }, 403);
    });
    await expectLater(
      api.post('/auth/login', authenticated: false),
      throwsA(isA<AppFailure>()),
    );
    await expectLater(api.get('/products'), throwsA(isA<AppFailure>()));
    expect(requests, 2);
  });

  test('a failed network write is never replayed', () async {
    var requests = 0;
    final api = client(FakeTokens(), (request) async {
      requests++;
      throw DioException(
        requestOptions: request,
        type: DioExceptionType.receiveTimeout,
      );
    });
    await expectLater(
      api.post('/inspections', idempotencyKey: 'i-1'),
      throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'TIMEOUT')),
    );
    expect(requests, 1);
  });

  test(
    'private photo requests renew the session before retrying bytes',
    () async {
      final api = client(FakeTokens(), (request) async {
        if (request.path.endsWith('/auth/refresh')) return refreshed();
        if (request.headers['Authorization'] == 'Bearer test-token') {
          return expired();
        }
        return ResponseBody.fromBytes([137, 80, 78, 71], 200);
      });
      expect(await api.getBytes('/products/p/photo'), [137, 80, 78, 71]);
    },
  );

  test('multipart photo payload survives one authenticated retry', () async {
    var uploads = 0;
    final api = client(FakeTokens(), (request) async {
      if (request.path.endsWith('/auth/refresh')) return refreshed();
      uploads++;
      expect(
        (request.data as FormData).files.single.value.filename,
        'photo.png',
      );
      return uploads == 1
          ? expired()
          : response({
              'data': {'uploaded': true},
            });
    });
    final form = FormData.fromMap({
      'photo': MultipartFile.fromBytes([1, 2, 3], filename: 'photo.png'),
    });
    expect(await api.post('/products/p/photo', data: form), {'uploaded': true});
    expect(uploads, 2);
  });

  test(
    'public health does not read credentials and appends API prefix once',
    () async {
      final tokens = FakeTokens();
      final api = client(tokens, (request) async {
        expect(
          request.uri.toString(),
          'https://api.example.com/api/v1/health/ready',
        );
        expect(request.headers.containsKey('Authorization'), false);
        return response({
          'data': {'status': 'ok'},
        });
      });
      expect(await api.get('/health/ready', authenticated: false), {
        'status': 'ok',
      });
      expect(tokens.reads, 0);
    },
  );
  test(
    'backend validation message, code and request ID survive transport',
    () async {
      final api = client(
        FakeTokens(),
        (_) async => response({
          'error': {
            'message': ['Nama wajib diisi', 'Harga tidak valid'],
            'code': 'VALIDATION_ERROR',
            'requestId': 'test-request',
          },
        }, 400),
      );
      await expectLater(
        api.post('/products'),
        throwsA(
          isA<AppFailure>()
              .having(
                (e) => e.message,
                'message',
                'Nama wajib diisi\nHarga tidak valid',
              )
              .having((e) => e.code, 'code', 'VALIDATION_ERROR')
              .having((e) => e.requestId, 'request ID', 'test-request'),
        ),
      );
    },
  );
  test(
    'a response from a previous account is not applied after session changes',
    () async {
      final tokens = FakeTokens();
      final started = Completer<void>();
      final pending = Completer<ResponseBody>();
      final api = client(tokens, (_) {
        started.complete();
        return pending.future;
      });
      final request = api.get('/products');
      final failure = expectLater(
        request,
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'SESSION_CHANGED'),
        ),
      );
      await started.future;
      await tokens.clear();
      pending.complete(
        response({
          'data': {'items': []},
        }),
      );
      await failure;
    },
  );
  test(
    'PUT, explicit operation key and no-content response are supported',
    () async {
      final api = client(FakeTokens(), (request) async {
        expect(request.method, 'PUT');
        expect(request.headers['Idempotency-Key'], 'operation-1');
        return ResponseBody.fromString('', 204);
      });
      expect(
        await api.put(
          '/stores/TOK-WS000001-000001/products/PRD-WS000001-000001/price',
          data: {'consignmentPrice': 8000},
          idempotencyKey: 'operation-1',
        ),
        isNull,
      );
    },
  );
}
