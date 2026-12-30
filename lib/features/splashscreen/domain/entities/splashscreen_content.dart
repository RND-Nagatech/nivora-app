enum SplashscreenStep { welcome, products, overview }

class SplashscreenContent {
  final String brand;
  final String tagline;
  final String actionLabel;
  final String? description;
  final String? skipLabel;
  final int pageIndex;
  final int pageCount;

  const SplashscreenContent({
    required this.brand,
    required this.tagline,
    required this.actionLabel,
    this.description,
    this.skipLabel,
    required this.pageIndex,
    required this.pageCount,
  }) : assert(pageCount > 0),
       assert(pageIndex >= 0 && pageIndex < pageCount);
}
