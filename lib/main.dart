import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app.dart';
import 'features/notifications/data/push_service.dart';
import 'utils/injector.dart';
import 'features/splashscreen/domain/repositories/splashscreen_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await FirebaseBootstrap.initialize();
  configureDependencies();
  getIt<PushService>().start();
  var introCompleted = false;
  try {
    introCompleted = await getIt<SplashscreenRepository>()
        .hasCompletedIntro()
        .timeout(const Duration(seconds: 3));
  } catch (_) {
    // Storage can be unavailable briefly; keep the entry screen usable.
  }
  runApp(NivoraApp(introCompleted: introCompleted));
}
