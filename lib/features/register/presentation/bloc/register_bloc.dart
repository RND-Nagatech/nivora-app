import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../shared/errors/app_failure.dart';
import '../../domain/usecases/submit_registration.dart';
import '../../domain/value_objects/register_validation.dart';
import 'register_event.dart';
import 'register_state.dart';

class RegisterBloc extends Bloc<RegisterEvent, RegisterState> {
  final SubmitRegistration submit;
  RegisterBloc(this.submit) : super(const RegisterState()) {
    on<RegisterEdited>((event, emit) {
      if (!state.busy &&
          state.status != RegisterStatus.success &&
          state.error != null) {
        emit(const RegisterState());
      }
    });
    on<RegisterSubmitted>((event, emit) async {
      if (state.busy || state.status == RegisterStatus.success) return;
      final input = event.input;
      if (RegisterValidation.name(input.name) != null ||
          RegisterValidation.email(input.email) != null ||
          RegisterValidation.phone(input.phone) != null ||
          RegisterValidation.password(input.password) != null ||
          RegisterValidation.confirmation(input.confirmation, input.password) !=
              null ||
          !input.acceptedTerms) {
        emit(
          const RegisterState(
            status: RegisterStatus.failure,
            error: 'Periksa data dan persetujuan ketentuan.',
          ),
        );
        return;
      }
      emit(const RegisterState(status: RegisterStatus.submitting));
      try {
        await submit(input);
        emit(const RegisterState(status: RegisterStatus.success));
      } on AppFailure catch (error) {
        emit(
          RegisterState(status: RegisterStatus.failure, error: error.message),
        );
      } catch (_) {
        emit(
          const RegisterState(
            status: RegisterStatus.failure,
            error: 'Pendaftaran belum berhasil. Coba kembali.',
          ),
        );
      }
    });
  }
}
