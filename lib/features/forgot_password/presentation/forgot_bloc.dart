import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../shared/errors/app_failure.dart';
import '../domain/forgot_repository.dart';

sealed class ForgotEvent {
  const ForgotEvent();
}

class ForgotSendRequested extends ForgotEvent {
  final String email;
  const ForgotSendRequested(this.email);
}

class ForgotVerifyRequested extends ForgotEvent {
  final String otp;
  const ForgotVerifyRequested(this.otp);
}

class ForgotResetRequested extends ForgotEvent {
  final String password, confirmation;
  const ForgotResetRequested(this.password, this.confirmation);
}

class ForgotBackRequested extends ForgotEvent {
  const ForgotBackRequested();
}

class ForgotTicked extends ForgotEvent {
  const ForgotTicked();
}

class ForgotEdited extends ForgotEvent {
  const ForgotEdited();
}

class ForgotState {
  final int step, remaining;
  final String email;
  final bool busy, done;
  final String? error;
  const ForgotState({
    this.step = 1,
    this.remaining = 0,
    this.email = '',
    this.busy = false,
    this.done = false,
    this.error,
  });
  ForgotState copy({
    int? step,
    int? remaining,
    String? email,
    bool? busy,
    bool? done,
    String? error,
    bool clearError = false,
  }) => ForgotState(
    step: step ?? this.step,
    remaining: remaining ?? this.remaining,
    email: email ?? this.email,
    busy: busy ?? this.busy,
    done: done ?? this.done,
    error: clearError ? null : error ?? this.error,
  );
}

class ForgotBloc extends Bloc<ForgotEvent, ForgotState> {
  final ForgotRepository repository;
  String? _resetToken;
  DateTime? _resendAt;
  ForgotBloc(this.repository) : super(const ForgotState()) {
    on<ForgotEdited>((event, emit) {
      if (state.error != null) emit(state.copy(clearError: true));
    });
    on<ForgotTicked>((event, emit) {
      if (_resendAt == null) return;
      final remaining =
          (_resendAt!.difference(DateTime.now()).inMilliseconds / 1000).ceil();
      final seconds = remaining < 0 ? 0 : remaining;
      if (seconds != state.remaining) emit(state.copy(remaining: seconds));
    });
    on<ForgotBackRequested>((event, emit) {
      if (state.busy) return;
      if (state.step == 3) _resetToken = null;
      if (state.step > 1) {
        emit(state.copy(step: state.step - 1, clearError: true));
      }
    });
    on<ForgotSendRequested>((event, emit) async {
      if (state.busy || (state.step == 2 && state.remaining > 0)) return;
      final email = event.email.trim().toLowerCase();
      if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
        emit(state.copy(error: 'Masukkan email yang valid.'));
        return;
      }
      emit(state.copy(busy: true, clearError: true));
      try {
        final cooldown = await repository.sendCode(email);
        _resetToken = null;
        _resendAt = DateTime.now().add(Duration(seconds: cooldown));
        emit(
          state.copy(
            step: 2,
            email: email,
            remaining: cooldown,
            busy: false,
            clearError: true,
          ),
        );
      } on AppFailure catch (e) {
        emit(state.copy(busy: false, error: e.message));
      } catch (_) {
        emit(
          state.copy(
            busy: false,
            error: 'Kode belum dapat dikirim. Coba lagi.',
          ),
        );
      }
    });
    on<ForgotVerifyRequested>((event, emit) async {
      if (state.busy || state.step != 2) return;
      if (!RegExp(r'^\d{6}$').hasMatch(event.otp)) {
        emit(state.copy(error: 'Masukkan 6 digit kode OTP.'));
        return;
      }
      emit(state.copy(busy: true, clearError: true));
      try {
        _resetToken = await repository.verifyCode(state.email, event.otp);
        emit(state.copy(step: 3, busy: false, clearError: true));
      } on AppFailure catch (e) {
        emit(state.copy(busy: false, error: e.message));
      } catch (_) {
        emit(
          state.copy(
            busy: false,
            error: 'Verifikasi belum berhasil. Coba lagi.',
          ),
        );
      }
    });
    on<ForgotResetRequested>((event, emit) async {
      if (state.busy || state.step != 3 || _resetToken == null) return;
      if (event.password.length < 12 || event.password.length > 128) {
        emit(state.copy(error: 'Password harus 12–128 karakter.'));
        return;
      }
      if (event.password != event.confirmation) {
        emit(state.copy(error: 'Konfirmasi password tidak sesuai.'));
        return;
      }
      emit(state.copy(busy: true, clearError: true));
      try {
        await repository.resetPassword(
          _resetToken!,
          event.password,
          event.confirmation,
        );
        _resetToken = null;
        emit(state.copy(busy: false, done: true));
      } on AppFailure catch (e) {
        emit(state.copy(busy: false, error: e.message));
      } catch (_) {
        emit(
          state.copy(
            busy: false,
            error: 'Password belum dapat disimpan. Coba lagi.',
          ),
        );
      }
    });
  }
}
