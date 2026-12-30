import '../../../../shared/errors/app_failure.dart';
import '../../domain/entities/service_health.dart';

class ServiceHealthModel {
  static ServiceHealth fromResponse(Object? response) {
    if (response is Map &&
        response['status'] == 'ok' &&
        response['database'] == 'connected' &&
        response['service'] == 'nivora-api' &&
        response['checkedAt'] is String) {
      final timestamp = response['checkedAt'] as String;
      final checkedAt = DateTime.tryParse(timestamp);
      if (checkedAt != null &&
          (timestamp.endsWith('Z') ||
              RegExp(r'[+-]\d{2}:\d{2}$').hasMatch(timestamp))) {
        return ServiceHealth(
          service: response['service'] as String,
          checkedAt: checkedAt.toUtc(),
        );
      }
    }
    throw const AppFailure(
      'Respons kesiapan layanan tidak sesuai.',
      code: 'INVALID_RESPONSE',
    );
  }
}
