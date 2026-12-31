import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../shared/errors/app_failure.dart';
import '../../domain/repositories/login_repository.dart';
import '../../domain/usecases/submit_login.dart';
import '../../domain/value_objects/login_input.dart';
import 'login_event.dart';
import 'login_state.dart';

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  final LoginRepository _repository;
  final SubmitLogin _submit;
  bool _inputEdited = false;
  bool _started = false;

  LoginBloc(this._repository, this._submit) : super(const LoginState()) {
    on<LoginStarted>((event, emit) async {
      if (_started || state.entry != null) return;
      _started = true;
      emit(state.copyWith(status: LoginStatus.restoring, clearError: true));
      try {
        try {
          final remembered = await _repository.readRememberedLogin();
          if (!emit.isDone && !_inputEdited && remembered != null) {
            emit(state.copyWith(rememberedIdentifier: remembered.identifier));
          }
        } catch (_) {
          /* Optional identifier prefill never blocks login. */
        }
        // Sesi tersimpan dipulihkan dahulu; token tidak dihapus hanya
        // karena halaman login tampil. Bila sesi valid, router mengarahkan
        // langsung ke Home. Bila refresh kedaluwarsa, restore() membersihkan
        // token lalu kembali ke form.
        final restored = await _repository.restore();
        if (!emit.isDone) {
          if (restored != null) {
            emit(state.copyWith(status: LoginStatus.ready, entry: restored));
          } else {
            emit(state.copyWith(status: LoginStatus.idle));
          }
        }
      } on AppFailure catch (error) {
        if (!emit.isDone) {
          // Gagal memeriksa (mis. offline): sesi disimpan tetap utuh dan
          // form tetap bisa dipakai untuk masuk manual.
          emit(
            state.copyWith(status: LoginStatus.failure, error: error.message),
          );
        }
      } catch (_) {
        if (!emit.isDone) {
          emit(
            state.copyWith(
              status: LoginStatus.failure,
              error: 'Sesi belum dapat diperiksa. Silakan masuk kembali.',
            ),
          );
        }
      }
    });
    on<LoginLogoutRequested>((event, emit) async {
      if (!state.authenticated || state.status == LoginStatus.signingOut) {
        return;
      }
      emit(state.copyWith(status: LoginStatus.signingOut, clearError: true));
      try {
        await _repository.logout();
        _started = false;
        _inputEdited = false;
        if (!emit.isDone) emit(const LoginState());
      } on AppFailure catch (error) {
        if (!emit.isDone) {
          emit(state.copyWith(status: LoginStatus.ready, error: error.message));
        }
      } catch (_) {
        if (!emit.isDone) {
          emit(
            state.copyWith(
              status: LoginStatus.ready,
              error: 'Belum dapat keluar. Periksa koneksi dan coba lagi.',
            ),
          );
        }
      }
    });
    on<LoginAccountDeleted>((event, emit) async {
      try {
        await _repository.clearDeletedAccount();
      } finally {
        _started = false;
        _inputEdited = false;
        emit(const LoginState());
      }
    });
    on<LoginCredentialsChanged>((event, emit) async {
      try {
        await _repository.clearDeletedAccount();
      } finally {
        _started = false;
        _inputEdited = false;
        emit(const LoginState());
      }
    });
    on<LoginInputEdited>((event, emit) {
      _inputEdited = true;
      if (state.busy) return;
      emit(state.copyWith(status: LoginStatus.idle, clearError: true));
    });
    on<LoginPasswordVisibilityToggled>((event, emit) {
      if (state.busy) return;
      emit(state.copyWith(obscurePassword: !state.obscurePassword));
    });
    on<LoginRememberMeChanged>((event, emit) async {
      if (state.busy) return;
      _inputEdited = true;
      emit(state.copyWith(rememberMe: event.value, clearError: true));
      if (!event.value) {
        try {
          await _repository.forgetRememberedLogin();
        } catch (_) {
          if (!emit.isDone && !state.busy && !state.rememberMe) {
            emit(
              state.copyWith(
                error:
                    'Data login tersimpan belum dapat dihapus. Silakan coba lagi.',
              ),
            );
          }
        }
      }
    });
    on<LoginSubmitted>((event, emit) async {
      if (state.busy) return;
      _inputEdited = true;
      final rememberMe = state.rememberMe;
      emit(state.copyWith(status: LoginStatus.submitting, clearError: true));
      try {
        final entry = await _submit(
          LoginInput(
            identifier: event.identifier,
            password: event.password,
            rememberMe: rememberMe,
          ),
        );
        if (!emit.isDone) {
          emit(state.copyWith(status: LoginStatus.ready, entry: entry));
        }
      } on AppFailure catch (error) {
        if (!emit.isDone) {
          emit(
            state.copyWith(status: LoginStatus.failure, error: error.message),
          );
        }
      } catch (_) {
        if (!emit.isDone) {
          emit(
            state.copyWith(
              status: LoginStatus.failure,
              error: 'Halaman belum dapat dibuka. Silakan coba lagi.',
            ),
          );
        }
      }
    });
  }
}
