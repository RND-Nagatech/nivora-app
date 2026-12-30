import 'package:flutter/material.dart';
import 'auth_input_style.dart';

class AuthTextField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String label;
  final String? hint;
  final IconData icon;
  final bool enabled;
  final bool obscureText;
  final List<String> autofillHints;
  final TextInputAction textInputAction;
  final TextInputType? keyboardType;
  final Widget? suffix;
  final String? Function(String?) validator;
  final void Function(String)? onChanged;
  final void Function(String)? onSubmitted;

  const AuthTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    required this.enabled,
    required this.validator,
    required this.autofillHints,
    required this.textInputAction,
    this.focusNode,
    this.hint,
    this.obscureText = false,
    this.keyboardType,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0C000000),
          blurRadius: 3,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: TextFormField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      obscureText: obscureText,
      enableSuggestions:
          !obscureText && keyboardType != TextInputType.visiblePassword,
      autocorrect: false,
      keyboardType: keyboardType,
      autofillHints: autofillHints,
      textInputAction: textInputAction,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      style: const TextStyle(
        color: AuthInputStyle.ink,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        height: 1.25,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        labelStyle: const TextStyle(color: AuthInputStyle.muted, fontSize: 16),
        prefixIcon: Icon(icon, size: 22, color: AuthInputStyle.muted),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        errorMaxLines: 3,
        border: _border(AuthInputStyle.border),
        enabledBorder: _border(AuthInputStyle.border),
        disabledBorder: _border(AuthInputStyle.border),
        focusedBorder: _border(AuthInputStyle.green),
        errorBorder: _border(Theme.of(context).colorScheme.error),
        focusedErrorBorder: _border(Theme.of(context).colorScheme.error),
      ),
    ),
  );

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: color),
  );
}
