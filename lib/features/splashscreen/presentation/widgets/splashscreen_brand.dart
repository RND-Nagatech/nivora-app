import 'package:flutter/material.dart';
import 'splashscreen_style.dart';

class SplashscreenBrand extends StatelessWidget {
  final String brand;
  final double logoSize;
  final double fontSize;

  const SplashscreenBrand({
    super.key,
    required this.brand,
    required this.logoSize,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Image.asset(
        SplashscreenStyle.logoAsset,
        key: const ValueKey('splashscreen-logo'),
        width: logoSize,
        height: logoSize,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        excludeFromSemantics: true,
      ),
      Text(
        brand,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: SplashscreenStyle.ink,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.6,
          height: 1.1,
        ),
      ),
    ],
  );
}
