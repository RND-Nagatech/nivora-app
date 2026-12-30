import 'package:flutter/material.dart';
import 'splashscreen_style.dart';

class SplashscreenInlineBrand extends StatelessWidget {
  final String brand;
  final double scale;
  const SplashscreenInlineBrand({
    super.key,
    required this.brand,
    this.scale = 1,
  });

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Image.asset(
        SplashscreenStyle.logoAsset,
        width: 76 * scale,
        height: 76 * scale,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        excludeFromSemantics: true,
      ),
      Text(
        brand,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: SplashscreenStyle.ink,
          fontSize: 36 * scale,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.1,
          height: 1.1,
        ),
      ),
    ],
  );
}
