import '../../domain/entities/splashscreen_content.dart';
import '../../domain/repositories/splashscreen_repository.dart';
import '../datasources/splashscreen_local_source.dart';
import '../datasources/splashscreen_progress_local_source.dart';

class SplashscreenRepositoryImpl implements SplashscreenRepository {
  final SplashscreenLocalSource _local;
  final SplashscreenProgressLocalSource _progress;
  const SplashscreenRepositoryImpl(this._local, this._progress);

  @override
  SplashscreenContent contentFor(SplashscreenStep step) =>
      _local.contentFor(step).toEntity();

  @override
  Future<bool> hasCompletedIntro() => _progress.hasCompleted();

  @override
  Future<void> completeIntro() => _progress.markCompleted();
}
