import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/features/splashscreen/data/datasources/splashscreen_progress_local_source.dart';

void main() {
  test(
    'intro completion survives reopen and resets when cache is cleared',
    () async {
      final cache = await Directory.systemTemp.createTemp('nivora-intro-');
      addTearDown(() async {
        if (await cache.exists()) await cache.delete(recursive: true);
      });

      SplashscreenProgressLocalSource source() =>
          SplashscreenProgressLocalSource(cacheDirectory: () async => cache);

      expect(await source().hasCompleted(), false);
      await source().markCompleted();
      expect(await source().hasCompleted(), true);

      await cache.delete(recursive: true);
      await cache.create();
      expect(await source().hasCompleted(), false);
    },
  );
}
