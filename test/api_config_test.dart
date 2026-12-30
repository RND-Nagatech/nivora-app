import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/shared/errors/app_failure.dart';
import 'package:nivora/shared/network/api_config.dart';

void main() {
  test('development URL keeps prefix and normalizes trailing slash', () {
    expect(
      const ApiConfig(
        rawBaseUrl: ' http://10.0.2.2:3200/api/v1/ ',
        releaseMode: false,
      ).baseUrl,
      'http://10.0.2.2:3200/api/v1',
    );
  });
  test('origin automatically receives the API prefix', () {
    expect(
      const ApiConfig(
        rawBaseUrl: 'http://192.168.31.125:3200',
        releaseMode: false,
      ).baseUrl,
      'http://192.168.31.125:3200/api/v1',
    );
  });
  test('missing URL and unsafe release URLs fail visibly', () {
    for (final value in [
      '',
      'http://api.example.com/api/v1',
      'https://user:secret@api.example.com/api/v1',
      'https://api.example.com/other-path',
      'https://api.example.com/api/v1?token=x',
    ]) {
      expect(
        () => ApiConfig(rawBaseUrl: value, releaseMode: true).baseUrl,
        throwsA(isA<AppFailure>()),
      );
    }
    expect(
      const ApiConfig(
        rawBaseUrl: 'https://api.example.com/api/v1',
        releaseMode: true,
      ).baseUrl,
      'https://api.example.com/api/v1',
    );
  });
}
