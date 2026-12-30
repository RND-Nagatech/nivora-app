import '../errors/app_failure.dart';
import '../../utils/constants.dart';

class ApiConfig {
  final String rawBaseUrl;
  final bool releaseMode;
  const ApiConfig({required this.rawBaseUrl, required this.releaseMode});
  String get baseUrl {
    final value = rawBaseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
    if (value.isEmpty) {
      throw const AppFailure(
        'Alamat layanan belum dikonfigurasi.',
        code: 'API_NOT_CONFIGURED',
      );
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != ApiConstants.prefix) ||
        (releaseMode && uri.scheme != 'https')) {
      throw const AppFailure(
        'Alamat layanan tidak valid. Gunakan origin atau akhiran /api/v1. Release memerlukan HTTPS.',
        code: 'API_CONFIG_INVALID',
      );
    }
    return uri.path.isEmpty ? '$value${ApiConstants.prefix}' : value;
  }
}
