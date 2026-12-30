import 'package:flutter/material.dart';
import '../../../../utils/app_assets.dart';
import 'login_style.dart';

class LoginHeader extends StatelessWidget {
  final bool compact;
  final double scale;
  const LoginHeader({super.key, required this.compact, required this.scale});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Image.asset(
        AppAssets.logo,
        width: (compact ? 80 : 92) * scale,
        height: (compact ? 80 : 92) * scale,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        excludeFromSemantics: true,
      ),
      Text(
        'NIVORA',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: LoginStyle.ink,
          fontSize: 38 * scale,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.3,
          height: 1.05,
        ),
      ),
      SizedBox(height: (compact ? 24 : 32) * scale),
      Text(
        'Masuk ke Akun',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: LoginStyle.ink,
          fontSize: 28 * scale,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          height: 1.2,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        'Kelola bisnis konsinyasi kamu',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: LoginStyle.muted,
          fontSize: 18 * scale,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.35,
          height: 1.35,
        ),
      ),
    ],
  );
}
