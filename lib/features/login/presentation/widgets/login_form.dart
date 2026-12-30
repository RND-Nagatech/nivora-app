import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../shared/widgets/plain_text_action.dart';
import '../../domain/value_objects/login_input.dart';
import '../bloc/login_bloc.dart';
import '../bloc/login_event.dart';
import '../bloc/login_state.dart';
import 'login_style.dart';
import 'login_submit_button.dart';
import '../../../../shared/widgets/auth_text_field.dart';

class LoginForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController identifier;
  final TextEditingController password;
  final FocusNode passwordFocus;
  final LoginState state;
  final VoidCallback onSubmit;
  final void Function(String) onInputEdited;
  final VoidCallback onRegister;
  final VoidCallback onForgotPassword;

  const LoginForm({
    super.key,
    required this.formKey,
    required this.identifier,
    required this.password,
    required this.passwordFocus,
    required this.state,
    required this.onSubmit,
    required this.onInputEdited,
    required this.onRegister,
    required this.onForgotPassword,
  });

  @override
  Widget build(BuildContext context) => AutofillGroup(
    onDisposeAction: AutofillContextAction.cancel,
    child: Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthTextField(
            key: const ValueKey('login-identifier'),
            controller: identifier,
            label: 'Email atau Nomor HP',
            hint: 'nama@email.com / 081234567890',
            icon: Icons.mark_email_unread_outlined,
            enabled: !state.busy,
            validator: LoginInput.identifierError,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.username],
            textInputAction: TextInputAction.next,
            onChanged: onInputEdited,
            onSubmitted: (_) => passwordFocus.requestFocus(),
          ),
          const SizedBox(height: 14),
          AuthTextField(
            key: const ValueKey('login-password'),
            controller: password,
            focusNode: passwordFocus,
            label: 'Password',
            hint: 'Masukkan password akun',
            icon: Icons.lock_outline_rounded,
            enabled: !state.busy,
            obscureText: state.obscurePassword,
            keyboardType: TextInputType.visiblePassword,
            validator: LoginInput.passwordError,
            autofillHints: const [AutofillHints.password],
            textInputAction: TextInputAction.done,
            onChanged: onInputEdited,
            onSubmitted: (_) => onSubmit(),
            suffix: IconButton(
              tooltip: state.obscurePassword
                  ? 'Tampilkan password'
                  : 'Sembunyikan password',
              onPressed: state.busy
                  ? null
                  : () => context.read<LoginBloc>().add(
                      const LoginPasswordVisibilityToggled(),
                    ),
              icon: Icon(
                state.obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: LoginStyle.muted,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    key: const ValueKey('login-remember'),
                    value: state.rememberMe,
                    activeColor: LoginStyle.green,
                    side: const BorderSide(color: LoginStyle.muted),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    onChanged: state.busy
                        ? null
                        : (value) => context.read<LoginBloc>().add(
                            LoginRememberMeChanged(value ?? false),
                          ),
                  ),
                  const Text(
                    'Ingat saya',
                    style: TextStyle(color: LoginStyle.muted, fontSize: 15),
                  ),
                ],
              ),
              PlainTextAction(
                key: const ValueKey('login-forgot-password'),
                label: 'Lupa password?',
                onPressed: state.busy ? null : onForgotPassword,
                color: LoginStyle.green,
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (state.error != null) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                state.error!,
                key: const ValueKey('login-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ],
          const SizedBox(height: 12),
          LoginSubmitButton(busy: state.busy, onPressed: onSubmit),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              const Text(
                'Belum punya akun?',
                style: TextStyle(color: LoginStyle.muted, fontSize: 16),
              ),
              PlainTextAction(
                key: const ValueKey('login-register'),
                label: 'Daftar',
                onPressed: state.busy ? null : onRegister,
                color: LoginStyle.green,
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
