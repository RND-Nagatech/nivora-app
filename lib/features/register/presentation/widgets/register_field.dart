import 'package:flutter/material.dart';
import '../../../../shared/widgets/auth_text_field.dart';
import '../../../../shared/widgets/auth_input_style.dart';

class RegisterField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData icon;
  final String? Function(String?) validator;
  final bool enabled, obscure;
  final VoidCallback? toggle;
  final TextInputType? keyboard;
  final List<String>? autofill;
  final TextInputAction action;
  final VoidCallback onEdited;
  final VoidCallback? onDone;
  const RegisterField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    required this.validator,
    required this.enabled,
    required this.onEdited,
    this.hint,
    this.obscure = false,
    this.toggle,
    this.keyboard,
    this.autofill,
    this.action = TextInputAction.next,
    this.onDone,
  });

  @override
  Widget build(BuildContext context) => AuthTextField(
    controller: controller,
    label: label,
    hint: hint,
    icon: icon,
    enabled: enabled,
    validator: validator,
    obscureText: obscure,
    keyboardType: keyboard,
    autofillHints: autofill ?? const [],
    textInputAction: action,
    onChanged: (_) => onEdited(),
    onSubmitted: (_) => onDone?.call(),
    suffix: toggle == null
        ? null
        : IconButton(
            tooltip: obscure ? 'Tampilkan password' : 'Sembunyikan password',
            onPressed: enabled ? toggle : null,
            icon: Icon(
              obscure
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: AuthInputStyle.muted,
            ),
          ),
  );
}
