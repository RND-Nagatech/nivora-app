import '../models/splashscreen_content_model.dart';
import '../../domain/entities/splashscreen_content.dart';

class SplashscreenLocalSource {
  const SplashscreenLocalSource();

  SplashscreenContentModel contentFor(SplashscreenStep step) => switch (step) {
    SplashscreenStep.welcome => const SplashscreenContentModel(
      brand: 'NIVORA',
      tagline: 'Kelola Titip Jual Lebih Mudah\n& Teratur',
      actionLabel: 'Mulai',
      pageIndex: 0,
      pageCount: 3,
    ),
    SplashscreenStep.products => const SplashscreenContentModel(
      brand: 'NIVORA',
      tagline: 'Kelola Produk Titip Jual',
      description:
          'Catat barang titipan, pantau stok,\ndan kelola penjualan dengan mudah.',
      actionLabel: 'Lanjut',
      skipLabel: 'Lewati',
      pageIndex: 1,
      pageCount: 3,
    ),
    SplashscreenStep.overview => const SplashscreenContentModel(
      brand: 'NIVORA',
      tagline: 'Pantau & Kelola Bisnis',
      description:
          'Lihat laporan penjualan, ingatkan\nbarang kedaluwarsa, dan jaga\nperforma usaha tetap optimal.',
      actionLabel: 'Mulai Sekarang',
      pageIndex: 2,
      pageCount: 3,
    ),
  };
}
