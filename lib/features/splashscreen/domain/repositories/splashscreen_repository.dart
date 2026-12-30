import '../entities/splashscreen_content.dart';

abstract interface class SplashscreenRepository {
  SplashscreenContent contentFor(SplashscreenStep step);
  Future<bool> hasCompletedIntro();
  Future<void> completeIntro();
}
