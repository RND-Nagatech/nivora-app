abstract class ChangePasswordRepository {
  Future<void> change(
    String currentPassword,
    String newPassword,
    String confirmation,
  );
}
