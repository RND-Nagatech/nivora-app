import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../shared/widgets/app_system_ui.dart';
import '../../../../shared/widgets/auth_text_field.dart';
import '../../../../utils/app_assets.dart';
import '../../login/presentation/widgets/login_style.dart';
import 'forgot_bloc.dart';

class ForgotPage extends StatefulWidget {
  final VoidCallback onBackToLogin;
  final VoidCallback onCompleted;
  const ForgotPage({
    super.key,
    required this.onBackToLogin,
    required this.onCompleted,
  });
  @override
  State<ForgotPage> createState() => _ForgotPageState();
}

class _ForgotPageState extends State<ForgotPage> {
  final _email = TextEditingController(),
      _otp = TextEditingController(),
      _password = TextEditingController(),
      _confirm = TextEditingController();
  Timer? _timer;
  bool _hidePassword = true, _hideConfirm = true;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) context.read<ForgotBloc>().add(const ForgotTicked());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in [_email, _otp, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _back() {
    final bloc = context.read<ForgotBloc>();
    if (bloc.state.busy) return;
    if (bloc.state.step == 1) {
      widget.onBackToLogin();
    } else {
      bloc.add(const ForgotBackRequested());
    }
  }

  void _submit(ForgotState state) {
    FocusScope.of(context).unfocus();
    final bloc = context.read<ForgotBloc>();
    if (state.busy) return;
    if (state.step == 1) bloc.add(ForgotSendRequested(_email.text));
    if (state.step == 2) bloc.add(ForgotVerifyRequested(_otp.text));
    if (state.step == 3) {
      bloc.add(ForgotResetRequested(_password.text, _confirm.text));
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: AppSystemUi.lightCanvas,
    child: PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: BlocConsumer<ForgotBloc, ForgotState>(
          listenWhen: (a, b) =>
              (!a.done && b.done) ||
              a.step != b.step ||
              (a.step == 2 && a.remaining == 0 && b.remaining > 0 && !b.busy),
          listener: (context, state) {
            if (state.step == 2) _otp.clear();
            if (state.done) {
              _password.clear();
              _confirm.clear();
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) widget.onCompleted();
              });
            }
          },
          builder: (context, state) => Stack(
            children: [
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 42,
                child: CustomPaint(painter: _WavePainter()),
              ),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: LayoutBuilder(
                      builder: (context, view) {
                        final compact = view.maxHeight < 690;
                        return SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: view.maxHeight - 40,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: IconButton(
                                    tooltip: 'Kembali',
                                    onPressed: state.busy ? null : _back,
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      elevation: 2,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.chevron_left_rounded,
                                      size: 28,
                                    ),
                                  ),
                                ),
                                SizedBox(height: compact ? 12 : 26),
                                const Text(
                                  'Lupa Password',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    color: LoginStyle.ink,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Ikuti langkah berikut untuk\nmengatur ulang password kamu.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: LoginStyle.muted,
                                    height: 1.35,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                _Progress(step: state.step),
                                SizedBox(height: compact ? 24 : 38),
                                Image.asset(
                                  switch (state.step) {
                                    1 => AppAssets.forgotEmail,
                                    2 => AppAssets.forgotOtp,
                                    _ => AppAssets.forgotNewPassword,
                                  },
                                  height: compact ? 130 : 170,
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.high,
                                  excludeFromSemantics: true,
                                ),
                                SizedBox(height: compact ? 14 : 24),
                                Text(
                                  switch (state.step) {
                                    1 => 'Masukkan Email Kamu',
                                    2 => 'Masukkan Kode OTP',
                                    _ => 'Buat Password Baru',
                                  },
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                    color: LoginStyle.ink,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  switch (state.step) {
                                    1 =>
                                      'Kami akan mengirimkan kode verifikasi (OTP) ke email yang terdaftar di akun kamu.',
                                    2 =>
                                      'Kami telah mengirimkan kode OTP ke\n${state.email}',
                                    _ =>
                                      'Masukkan password baru untuk akun kamu.',
                                  },
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: LoginStyle.muted,
                                    height: 1.35,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                if (state.step == 1)
                                  AuthTextField(
                                    controller: _email,
                                    label: 'Email',
                                    hint: 'nama@email.com',
                                    icon: Icons.mail_outline_rounded,
                                    enabled: !state.busy,
                                    validator: (_) => null,
                                    autofillHints: const [AutofillHints.email],
                                    textInputAction: TextInputAction.done,
                                    keyboardType: TextInputType.emailAddress,
                                    onChanged: (_) => context
                                        .read<ForgotBloc>()
                                        .add(const ForgotEdited()),
                                    onSubmitted: (_) => _submit(state),
                                  ),
                                if (state.step == 2) ...[
                                  _OtpBoxes(
                                    controller: _otp,
                                    enabled: !state.busy,
                                    onChanged: () => context
                                        .read<ForgotBloc>()
                                        .add(const ForgotEdited()),
                                  ),
                                  const SizedBox(height: 18),
                                  Center(
                                    child: state.remaining > 0
                                        ? Text(
                                            'Kirim ulang dalam ${state.remaining ~/ 60}:${(state.remaining % 60).toString().padLeft(2, '0')}',
                                            style: const TextStyle(
                                              color: LoginStyle.muted,
                                              fontSize: 13,
                                            ),
                                          )
                                        : TextButton(
                                            onPressed: state.busy
                                                ? null
                                                : () => context
                                                      .read<ForgotBloc>()
                                                      .add(
                                                        ForgotSendRequested(
                                                          state.email,
                                                        ),
                                                      ),
                                            style: TextButton.styleFrom(
                                              foregroundColor: LoginStyle.green,
                                              textStyle: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            child: const Text(
                                              'Kirim ulang OTP',
                                            ),
                                          ),
                                  ),
                                ],
                                if (state.step == 3) ...[
                                  AuthTextField(
                                    controller: _password,
                                    label: 'Password Baru',
                                    hint: 'Minimal 12 karakter',
                                    icon: Icons.lock_outline_rounded,
                                    enabled: !state.busy,
                                    validator: (_) => null,
                                    autofillHints: const [
                                      AutofillHints.newPassword,
                                    ],
                                    textInputAction: TextInputAction.next,
                                    keyboardType: TextInputType.visiblePassword,
                                    obscureText: _hidePassword,
                                    onChanged: (_) => context
                                        .read<ForgotBloc>()
                                        .add(const ForgotEdited()),
                                    suffix: IconButton(
                                      tooltip: _hidePassword
                                          ? 'Tampilkan password'
                                          : 'Sembunyikan password',
                                      onPressed: () => setState(
                                        () => _hidePassword = !_hidePassword,
                                      ),
                                      icon: Icon(
                                        _hidePassword
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  AuthTextField(
                                    controller: _confirm,
                                    label: 'Konfirmasi Password',
                                    hint: 'Ulangi password baru',
                                    icon: Icons.lock_outline_rounded,
                                    enabled: !state.busy,
                                    validator: (_) => null,
                                    autofillHints: const [
                                      AutofillHints.newPassword,
                                    ],
                                    textInputAction: TextInputAction.done,
                                    keyboardType: TextInputType.visiblePassword,
                                    obscureText: _hideConfirm,
                                    onChanged: (_) => context
                                        .read<ForgotBloc>()
                                        .add(const ForgotEdited()),
                                    onSubmitted: (_) => _submit(state),
                                    suffix: IconButton(
                                      tooltip: _hideConfirm
                                          ? 'Tampilkan password'
                                          : 'Sembunyikan password',
                                      onPressed: () => setState(
                                        () => _hideConfirm = !_hideConfirm,
                                      ),
                                      icon: Icon(
                                        _hideConfirm
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  const Row(
                                    children: [
                                      Icon(
                                        Icons.check_circle,
                                        color: LoginStyle.green,
                                        size: 18,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Minimal 12 karakter.',
                                        style: TextStyle(
                                          color: LoginStyle.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                if (state.error != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 12),
                                    child: Semantics(
                                      liveRegion: true,
                                      child: Text(
                                        state.error!,
                                        style: TextStyle(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.error,
                                        ),
                                      ),
                                    ),
                                  ),
                                SizedBox(height: compact ? 24 : 40),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LoginStyle.actionGradient,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: FilledButton(
                                    onPressed: state.busy
                                        ? null
                                        : () => _submit(state),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.transparent,
                                      disabledBackgroundColor:
                                          Colors.transparent,
                                      foregroundColor: Colors.white,
                                      shadowColor: Colors.transparent,
                                      minimumSize: const Size.fromHeight(54),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      textStyle: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    child: state.busy
                                        ? const SizedBox(
                                            width: 23,
                                            height: 23,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : Text(switch (state.step) {
                                            1 => 'Kirim Kode OTP',
                                            2 => 'Verifikasi',
                                            _ => 'Simpan Password',
                                          }),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Progress extends StatelessWidget {
  final int step;
  const _Progress({required this.step});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Stack(
      children: [
        Positioned(
          top: 17,
          left: constraints.maxWidth / 6,
          right: constraints.maxWidth / 6,
          child: Row(
            children: [
              for (var segment = 1; segment <= 2; segment++)
                Expanded(
                  child: Container(
                    height: 3,
                    color: step > segment
                        ? LoginStyle.green
                        : const Color(0xFFE2E4E8),
                  ),
                ),
            ],
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (index, label) in [
              'Email',
              'Kode OTP',
              'Password Baru',
            ].indexed)
              Expanded(
                child: Column(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: step >= index + 1
                            ? LoginStyle.green
                            : const Color(0xFFE9EAED),
                      ),
                      child: Text(
                        step > index + 1 ? '✓' : '${index + 1}',
                        style: TextStyle(
                          color: step >= index + 1
                              ? Colors.white
                              : LoginStyle.ink,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: step >= index + 1
                            ? LoginStyle.green
                            : LoginStyle.ink,
                        fontWeight: step == index + 1
                            ? FontWeight.bold
                            : FontWeight.w400,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

class _OtpBoxes extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onChanged;
  const _OtpBoxes({
    required this.controller,
    required this.enabled,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            return Row(
              children: List.generate(6, (index) {
                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    height: 54,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: LoginStyle.border),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x12000000),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      index < value.text.length ? value.text[index] : '',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              }),
            );
          },
        ),
        Positioned.fill(
          child: Semantics(
            label: 'Kode OTP enam digit',
            child: TextField(
              controller: controller,
              enabled: enabled,
              autofocus: true,
              showCursor: false,
              style: const TextStyle(color: Colors.transparent),
              autofillHints: const [AutofillHints.oneTimeCode],
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => onChanged(),
              decoration: const InputDecoration(
                counterText: '',
                border: InputBorder.none,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final light = Path()
      ..moveTo(0, 13)
      ..quadraticBezierTo(size.width * .25, -4, size.width * .5, 20)
      ..quadraticBezierTo(size.width * .77, 34, size.width, 8)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(light, Paint()..color = const Color(0xFFE7FBDD));
    final dark = Path()
      ..moveTo(0, 30)
      ..quadraticBezierTo(size.width * .3, 11, size.width * .55, 33)
      ..quadraticBezierTo(size.width * .77, 10, size.width, 30)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(dark, Paint()..color = const Color(0xFFCBF2BC));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
