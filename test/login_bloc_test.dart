import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/features/login/domain/entities/login_entry.dart';
import 'package:nivora/features/login/domain/repositories/login_repository.dart';
import 'package:nivora/features/login/domain/usecases/submit_login.dart';
import 'package:nivora/features/login/domain/value_objects/login_input.dart';
import 'package:nivora/features/login/presentation/bloc/login_bloc.dart';
import 'package:nivora/features/login/presentation/bloc/login_event.dart';
import 'package:nivora/features/login/presentation/bloc/login_state.dart';
import 'package:nivora/shared/errors/app_failure.dart';

const entry = LoginEntry(
  user: LoginUser(id: 'USR-000001', name: 'Owner', email: 'owner@example.test'),
);

class FakeRepository implements LoginRepository {
  int calls = 0;
  bool prepared = false;
  Future<LoginEntry> Function()? onLogin;
  Future<RememberedLogin?> Function()? onRemembered;
  bool logoutFails = false;
  @override
  Future<LoginEntry> login(LoginInput input) async {
    calls++;
    return onLogin == null ? entry : await onLogin!();
  }

  @override
  Future<LoginEntry?> restore() async =>
      throw StateError('Do not auto restore');
  @override
  Future<void> prepareForLogin() async {
    prepared = true;
  }

  @override
  Future<RememberedLogin?> readRememberedLogin() async =>
      onRemembered == null ? null : await onRemembered!();
  @override
  Future<void> forgetRememberedLogin() async {}
  @override
  Future<void> forgetRememberedPassword() async {}
  @override
  Future<void> clearDeletedAccount() async {}
  @override
  Future<void> logout() async {
    if (logoutFails) {
      throw const AppFailure(
        'Server belum dapat dihubungi.',
        code: 'NETWORK_ERROR',
      );
    }
  }
}

void main() {
  test('opening Login stays on the form even with a stored session', () async {
    final repository = FakeRepository();
    final bloc = LoginBloc(repository, SubmitLogin(repository));
    addTearDown(bloc.close);
    final idle = bloc.stream.firstWhere(
      (state) => state.status == LoginStatus.idle,
    );
    bloc.add(const LoginStarted());
    final state = await idle;
    expect(repository.prepared, true);
    expect(state.authenticated, false);
  });
  test('invalid form cannot call the login repository', () async {
    final repository = FakeRepository();
    await expectLater(
      SubmitLogin(repository)(
        const LoginInput(
          identifier: 'invalid',
          password: 'x',
          rememberMe: true,
        ),
      ),
      throwsA(isA<AppFailure>()),
    );
    expect(repository.calls, 0);
    expect(LoginInput.normalizePhone('081234567890'), '+6281234567890');
  });
  test('duplicate submit is held until the server result arrives', () async {
    final repository = FakeRepository();
    final result = Completer<LoginEntry>();
    repository.onLogin = () => result.future;
    final bloc = LoginBloc(repository, SubmitLogin(repository));
    addTearDown(bloc.close);
    final busy = bloc.stream.firstWhere(
      (state) => state.status == LoginStatus.submitting,
    );
    bloc.add(
      const LoginSubmitted(
        identifier: 'owner@example.test',
        password: 'password',
      ),
    );
    await busy;
    bloc.add(
      const LoginSubmitted(
        identifier: 'owner@example.test',
        password: 'password',
      ),
    );
    final ready = bloc.stream.firstWhere(
      (state) => state.status == LoginStatus.ready,
    );
    result.complete(entry);
    expect((await ready).authenticated, true);
    expect(repository.calls, 1);
  });
  test(
    'server rejection remains visible and never authenticates the form',
    () async {
      final repository = FakeRepository()
        ..onLogin = () async => throw const AppFailure(
          'Password tidak sesuai.',
          code: 'UNAUTHENTICATED',
        );
      final bloc = LoginBloc(repository, SubmitLogin(repository));
      addTearDown(bloc.close);
      final failed = bloc.stream.firstWhere(
        (state) => state.status == LoginStatus.failure,
      );
      bloc.add(
        const LoginSubmitted(
          identifier: 'owner@example.test',
          password: 'wrong',
        ),
      );
      final state = await failed;
      expect(state.error, 'Password tidak sesuai.');
      expect(state.authenticated, false);
      expect(state.entry, isNull);
    },
  );
  test('late identifier prefill does not overwrite an edited form', () async {
    final remembered = Completer<RememberedLogin?>();
    final repository = FakeRepository()..onRemembered = () => remembered.future;
    final bloc = LoginBloc(repository, SubmitLogin(repository));
    addTearDown(bloc.close);
    final restoring = bloc.stream.firstWhere(
      (state) => state.status == LoginStatus.restoring,
    );
    bloc.add(const LoginStarted());
    await restoring;
    bloc.add(const LoginInputEdited());
    final idle = bloc.stream.firstWhere(
      (state) => state.status == LoginStatus.idle,
    );
    remembered.complete(const RememberedLogin('old@example.test'));
    expect((await idle).rememberedIdentifier, isNull);
  });
  test(
    'logout can be retried after a network failure and clears auth after success',
    () async {
      final repository = FakeRepository();
      final bloc = LoginBloc(repository, SubmitLogin(repository));
      addTearDown(bloc.close);
      final ready = bloc.stream.firstWhere((state) => state.authenticated);
      bloc.add(
        const LoginSubmitted(
          identifier: 'owner@example.test',
          password: 'password',
        ),
      );
      await ready;
      repository.logoutFails = true;
      final failed = bloc.stream.firstWhere(
        (state) => state.status == LoginStatus.ready && state.error != null,
      );
      bloc.add(const LoginLogoutRequested());
      expect((await failed).authenticated, true);
      repository.logoutFails = false;
      final loggedOut = bloc.stream.firstWhere(
        (state) => state.status == LoginStatus.idle && state.entry == null,
      );
      bloc.add(const LoginLogoutRequested());
      expect((await loggedOut).authenticated, false);
    },
  );
}
