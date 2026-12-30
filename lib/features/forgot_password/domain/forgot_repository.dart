abstract interface class ForgotRepository {
  Future<int> sendCode(String email);
  Future<String> verifyCode(String email, String otp);
  Future<void> resetPassword(
    String token,
    String password,
    String confirmation,
  );
}
