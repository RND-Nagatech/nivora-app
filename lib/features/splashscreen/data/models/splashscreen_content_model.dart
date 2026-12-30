import '../../domain/entities/splashscreen_content.dart';

class SplashscreenContentModel {
  final String brand;
  final String tagline;
  final String actionLabel;
  final String? description;
  final String? skipLabel;
  final int pageIndex;
  final int pageCount;

  const SplashscreenContentModel({
    required this.brand,
    required this.tagline,
    required this.actionLabel,
    this.description,
    this.skipLabel,
    required this.pageIndex,
    required this.pageCount,
  });

  SplashscreenContent toEntity() => SplashscreenContent(
    brand: brand,
    tagline: tagline,
    actionLabel: actionLabel,
    description: description,
    skipLabel: skipLabel,
    pageIndex: pageIndex,
    pageCount: pageCount,
  );
}
