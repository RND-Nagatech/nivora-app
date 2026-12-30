import 'package:flutter/material.dart';
import 'login_style.dart';

class LoginSubmitButton extends StatelessWidget {
  final bool busy;
  final VoidCallback? onPressed;
  const LoginSubmitButton({super.key, required this.busy, this.onPressed});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LoginStyle.actionGradient,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1712A82B),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: FilledButton(
      key: const ValueKey('login-submit'),
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        disabledBackgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        disabledForegroundColor: Colors.white70,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      ),
      child: busy
          ? Semantics(
              label: 'Sedang memproses login',
              child: const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            )
          : const Text('Masuk'),
    ),
  );
}
