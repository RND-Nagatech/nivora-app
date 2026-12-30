abstract interface class AccountDeletionRepository {
  Future<void> delete(String password);
}
