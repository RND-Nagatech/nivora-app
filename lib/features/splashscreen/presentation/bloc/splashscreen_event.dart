sealed class SplashscreenEvent {
  const SplashscreenEvent();
}

final class SplashscreenContinueRequested extends SplashscreenEvent {
  const SplashscreenContinueRequested();
}

final class SplashscreenContinueAcknowledged extends SplashscreenEvent {
  const SplashscreenContinueAcknowledged();
}

final class SplashscreenSkipRequested extends SplashscreenEvent {
  const SplashscreenSkipRequested();
}
