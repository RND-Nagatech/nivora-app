import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

const _timerKey = 'nivora.debug.requestTimer';

// PrettyDioLogger prints the full URI; omit requests containing query/user data.
bool _canLog(RequestOptions options) =>
    options.uri.userInfo.isEmpty &&
    !options.uri.hasQuery &&
    !options.uri.hasFragment;

void attachDebugNetworkLogging(
  Dio dio, {
  void Function(String message)? printer,
}) {
  if (!kDebugMode) return;
  final output = printer ?? (String line) => debugPrint(line);

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        if (_canLog(options)) {
          options.extra[_timerKey] = Stopwatch()..start();
        }
        handler.next(options);
      },
      onResponse: (response, handler) {
        final timer = response.requestOptions.extra.remove(_timerKey);
        if (timer is Stopwatch) timer.stop();
        handler.next(response);
      },
      onError: (error, handler) {
        final timer = error.requestOptions.extra.remove(_timerKey);
        if (timer is Stopwatch) timer.stop();
        if (_canLog(error.requestOptions)) {
          final elapsed = timer is Stopwatch ? timer.elapsedMilliseconds : 0;
          output('');
          output(
            '╔╣ DioError ║ ${error.requestOptions.method} ║ '
            'Status: ${error.response?.statusCode ?? "—"} ║ Time: $elapsed ms',
          );
          output('║ ${error.requestOptions.uri}');
          output('║ Type: ${error.type.name}');
          output('╚${'═' * 90}╝');
        }
        // Never replace the exception: ApiClient needs the original server body.
        handler.next(error);
      },
    ),
  );
  dio.interceptors.add(
    PrettyDioLogger(
      enabled: kDebugMode,
      request: true,
      requestHeader: false,
      requestBody: false,
      responseHeader: false,
      responseBody: false,
      // v1.4.0 prints error response bodies regardless of responseBody.
      // The interceptor above logs only method/URI/status/type/duration instead.
      error: false,
      compact: true,
      maxWidth: 90,
      filter: (options, _) => _canLog(options),
      logPrint: (value) => output(value.toString()),
    ),
  );
}
