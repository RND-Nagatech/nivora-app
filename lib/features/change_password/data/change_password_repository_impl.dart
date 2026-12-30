import '../../../shared/network/api_client.dart';
import '../../../utils/constants.dart';
import '../domain/change_password_repository.dart';

class ChangePasswordRepositoryImpl implements ChangePasswordRepository {
  final ApiClient api;
  const ChangePasswordRepositoryImpl(this.api);
  @override
  Future<void> change(
    String currentPassword,
    String newPassword,
    String confirmation,
  ) async {
    await api.post(
      ApiConstants.changePassword,
      data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
        'newPasswordConfirmation': confirmation,
      },
    );
  }
}
