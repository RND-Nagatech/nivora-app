import '../../domain/entities/splashscreen_content.dart';

enum SplashscreenNavigation { idle, next, skip }

class SplashscreenState {
  final SplashscreenContent content;
  final SplashscreenNavigation navigation;
  bool get navigationPending => navigation != SplashscreenNavigation.idle;

  const SplashscreenState({
    required this.content,
    this.navigation = SplashscreenNavigation.idle,
  });
}
