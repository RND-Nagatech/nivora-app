import '../../../shared/network/api_client.dart';
import '../../../utils/constants.dart';
import '../domain/account_deletion_repository.dart';

class AccountDeletionRepositoryImpl implements AccountDeletionRepository {
  final ApiClient api;
  const AccountDeletionRepositoryImpl(this.api);
  @override
  Future<void> delete(String password) async {
    await api.post(
      ApiConstants.deleteAccount,
      data: {'password': password, 'confirmation': 'HAPUS AKUN'},
    );
  }
}
