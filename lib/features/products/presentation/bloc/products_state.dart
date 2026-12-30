import '../../domain/entities/product.dart';

enum ProductsStatus { initial, loading, ready, submitting, saved, failure }

class ProductsState {
  final ProductsStatus status;
  final bool workspaceReady;
  final bool workspaceKnown;
  final List<Product> items;
  final int total;
  final int page;
  final String search;
  final String? error;
  final bool photoFailed;
  const ProductsState({
    this.status = ProductsStatus.initial,
    this.workspaceReady = false,
    this.workspaceKnown = false,
    this.items = const [],
    this.total = 0,
    this.page = 1,
    this.search = '',
    this.error,
    this.photoFailed = false,
  });
}
