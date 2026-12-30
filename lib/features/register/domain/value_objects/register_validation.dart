import '../../../login/domain/value_objects/login_input.dart';

abstract final class RegisterValidation {
  static String? name(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty
        ? 'Masukkan nama lengkap.'
        : text.length > 100
        ? 'Nama maksimal 100 karakter.'
        : null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    return text.length <= 254 &&
            RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)
        ? null
        : 'Masukkan email yang valid.';
  }

  static String? phone(String? value) =>
      LoginInput.normalizePhone(value?.trim() ?? '') == null
      ? 'Masukkan nomor HP Indonesia yang valid.'
      : null;
  static String? password(String? value) =>
      value == null || value.length < 12 || value.length > 128
      ? 'Password harus 12–128 karakter.'
      : null;
  static String? confirmation(String? value, String password) =>
      value != password ? 'Konfirmasi password tidak sesuai.' : null;
}
