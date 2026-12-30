import 'package:flutter/material.dart';
import '../../../../shared/widgets/app_system_ui.dart';
import '../../../../utils/app_assets.dart';

abstract final class SplashscreenStyle {
  static const background = Colors.white;
  static const ink = Color(0xFF080808);
  static const green = Color(0xFF1AA735);
  static const inactiveDot = Color(0xFFDEE5E0);
  static const logoAsset = AppAssets.logo;
  static const illustrationAsset = AppAssets.splashWelcome;
  static const description = Color(0xFF4C4C4C);
  static const actionGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF31C34D), Color(0xFF0B982C)],
  );

  static const systemUi = AppSystemUi.lightCanvas;
}
