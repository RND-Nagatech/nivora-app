import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// The cache marker is per account and is removed when app cache is cleared.
class SetupTourInstallStore {
  const SetupTourInstallStore();

  Future<File> _marker(String userId) async {
    final directory = await getTemporaryDirectory();
    final safeId = userId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return File(
      '${directory.path}${Platform.pathSeparator}nivora_setup_tour_v1_$safeId',
    );
  }

  Future<bool> shouldStart(String userId, {required bool serverSeen}) async {
    try {
      return !(await _marker(userId)).existsSync();
    } catch (_) {
      return !serverSeen;
    }
  }

  Future<void> markStarted(String userId) async {
    try {
      await (await _marker(userId)).writeAsString('1', flush: true);
    } catch (_) {
      // The server acknowledgement remains the fallback.
    }
  }
}
