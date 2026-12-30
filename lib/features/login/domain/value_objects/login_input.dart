class LoginInput {
  final String identifier;
  final String password;
  final bool rememberMe;

  const LoginInput({
    required this.identifier,
    required this.password,
    required this.rememberMe,
  });

  static String? identifierError(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Masukkan email atau nomor HP Anda.';
    if (text.length > 254) return 'Email atau nomor HP terlalu panjang.';
    if (RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)) return null;
    if (normalizePhone(text) != null) return null;
    return 'Masukkan email atau nomor HP Indonesia yang valid.';
  }

  static String? passwordError(String? value) {
    if (value == null || value.isEmpty) return 'Masukkan password Anda.';
    if (value.length > 256) return 'Password terlalu panjang.';
    // Login must accept existing credentials; registration owns strength rules.
    return null;
  }

  static String? normalizePhone(String value) {
    if (value.length > 32 || !RegExp(r'^[+\d\s()-]+$').hasMatch(value)) {
      return null;
    }
    var phone = value.replaceAll(RegExp(r'[\s()-]'), '');
    if (phone.startsWith('0')) {
      phone = '+62${phone.substring(1)}';
    } else if (phone.startsWith('62')) {
      phone = '+$phone';
    }
    return RegExp(r'^\+628[1-9]\d{7,10}$').hasMatch(phone) ? phone : null;
  }

  LoginInput normalized() => LoginInput(
    identifier: identifier.contains('@')
        ? identifier.trim().toLowerCase()
        : normalizePhone(identifier.trim()) ?? identifier.trim(),
    password: password,
    rememberMe: rememberMe,
  );
}
