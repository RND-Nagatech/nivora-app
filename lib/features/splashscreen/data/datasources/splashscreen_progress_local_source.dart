import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// The marker intentionally lives in the OS cache directory. Clearing app
/// cache removes it, so the introduction can be shown again.
class SplashscreenProgressLocalSource {
  final Future<Directory> Function() _cacheDirectory;
  const SplashscreenProgressLocalSource({
    Future<Directory> Function()? cacheDirectory,
  }) : _cacheDirectory = cacheDirectory ?? getTemporaryDirectory;

  static const _marker = 'nivora_intro_complete_v1';

  Future<File> _file() async {
    final cache = await _cacheDirectory();
    return File('${cache.path}${Platform.pathSeparator}$_marker');
  }

  Future<bool> hasCompleted() async => (await _file()).exists();

  Future<void> markCompleted() async {
    final file = await _file();
    await file.writeAsString('1', flush: true);
  }
}
