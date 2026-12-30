import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../shared/errors/app_failure.dart';
import '../domain/change_password_repository.dart';
import 'change_password_event.dart';
import 'change_password_state.dart';
export 'change_password_event.dart';
export 'change_password_state.dart';

class ChangePasswordBloc
    extends Bloc<ChangePasswordEvent, ChangePasswordState> {
  final ChangePasswordRepository repository;
  ChangePasswordBloc(this.repository) : super(const ChangePasswordState()) {
    on<ChangePasswordSubmitted>((event, emit) async {
      if (state.status == ChangePasswordStatus.submitting) return;
      emit(const ChangePasswordState(status: ChangePasswordStatus.submitting));
      try {
        await repository.change(event.current, event.next, event.confirmation);
        emit(const ChangePasswordState(status: ChangePasswordStatus.success));
      } on AppFailure catch (error) {
        emit(
          ChangePasswordState(
            status: ChangePasswordStatus.failure,
            error: error.message,
          ),
        );
      } catch (_) {
        emit(
          const ChangePasswordState(
            status: ChangePasswordStatus.failure,
            error: 'Password belum dapat diperbarui. Coba lagi.',
          ),
        );
      }
    });
  }
}
