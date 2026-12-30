import 'package:flutter/material.dart';
import '../../../../shared/widgets/auth_input_style.dart';

abstract final class LoginStyle {
  static const background = Colors.white;
  static const ink = AuthInputStyle.ink;
  static const muted = AuthInputStyle.muted;
  static const green = AuthInputStyle.green;
  static const border = AuthInputStyle.border;
  static const actionGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2CBE36), Color(0xFF00980D)],
  );
}
