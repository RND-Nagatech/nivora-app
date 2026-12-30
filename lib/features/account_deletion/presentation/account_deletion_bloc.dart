import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/account_deletion_repository.dart';
import 'account_deletion_event.dart';
import 'account_deletion_state.dart';
export 'account_deletion_event.dart';
export 'account_deletion_state.dart';

class AccountDeletionBloc
    extends Bloc<AccountDeletionEvent, AccountDeletionState> {
  final AccountDeletionRepository repository;
  AccountDeletionBloc(this.repository) : super(const AccountDeletionState()) {
    on<AccountDeletionSubmitted>((event, emit) async {
      if (state.status == AccountDeletionStatus.submitting) return;
      emit(
        const AccountDeletionState(status: AccountDeletionStatus.submitting),
      );
      try {
        await repository.delete(event.password);
        emit(const AccountDeletionState(status: AccountDeletionStatus.success));
      } catch (error) {
        emit(
          AccountDeletionState(
            status: AccountDeletionStatus.failure,
            error: error.toString(),
          ),
        );
      }
    });
  }
}
