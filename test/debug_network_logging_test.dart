import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/shared/network/debug_network_logging.dart';

class ErrorAdapter implements HttpClientAdapter {
  final Object body;
  ErrorAdapter(this.body);
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    jsonEncode(body),
    401,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
  @override
  void close({bool force = false}) {}
}

void main() {
  test(
    'error logs omit credentials but preserve the original exception body',
    () async {
      final body = {
        'error': {
          'message': 'SERVER_MESSAGE_WITH_PRIVATE_DATA',
          'code': 'UNAUTHENTICATED',
        },
        'accessToken': 'PRIVATE_ACCESS_TOKEN',
        'refreshToken': 'PRIVATE_REFRESH_TOKEN',
      };
      final logs = <String>[];
      final dio = Dio()..httpClientAdapter = ErrorAdapter(body);
      addTearDown(() => dio.close(force: true));
      attachDebugNetworkLogging(dio, printer: logs.add);
      await expectLater(
        dio.post<Object?>(
          'https://api.example.test/api/v1/auth/login',
          data: {'identifier': 'PRIVATE_EMAIL', 'password': 'PRIVATE_PASSWORD'},
          options: Options(headers: {'Authorization': 'PRIVATE_AUTH_HEADER'}),
        ),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.data,
            'original backend response',
            body,
          ),
        ),
      );
      final text = logs.join('\n');
      expect(text, contains('DioError'));
      expect(text, contains('Status: 401'));
      expect(text, isNot(contains('PRIVATE_')));
      expect(text, isNot(contains('SERVER_MESSAGE_WITH_PRIVATE_DATA')));
    },
  );

  test('query parameters are not included in debug output', () async {
    final logs = <String>[];
    final dio = Dio()
      ..httpClientAdapter = ErrorAdapter({'private': 'RESPONSE_SECRET'});
    addTearDown(() => dio.close(force: true));
    attachDebugNetworkLogging(dio, printer: logs.add);
    await expectLater(
      dio.get<Object?>(
        'https://api.example.test/api/v1/search',
        queryParameters: {'query': 'QUERY_SECRET'},
      ),
      throwsA(isA<DioException>()),
    );
    expect(logs, isEmpty);
  });
}
