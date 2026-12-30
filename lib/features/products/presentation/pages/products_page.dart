import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../setup_guide/presentation/setup_tour.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../routing/app_routes.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_scroll_aware_header.dart';
import '../../../../utils/app_assets.dart';
import '../../../../utils/color.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/products_repository.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import '../bloc/products_state.dart';

class ProductsPage extends StatefulWidget {
  final VoidCallback onBack;
  final ProductsRepository repository;
  final String userName;

  const ProductsPage({
    super.key,
    required this.onBack,
    required this.repository,
    required this.userName,
  });
  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  final ScrollController _scrollController = ScrollController();
  final search = TextEditingController();
  final businessName = TextEditingController();
  Timer? debounce;
  bool openFormAfterWorkspace = false;
  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    businessName.dispose();
    super.dispose();
  }

  void _search(String value) {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        context.read<ProductsBloc>().add(
          ProductsRequested(search: value.trim()),
        );
      }
    });
  }

  Future<void> _openForm([Product? product]) async {
    final result = await context.push<bool>(
      AppRoutes.productForm,
      extra: product,
    );
    if (result == true && mounted) {
      context.read<ProductsBloc>().add(
        ProductsRequested(search: search.text.trim()),
      );
    }
  }

  Future<void> _addProduct() async {
    final bloc = context.read<ProductsBloc>();
    if (bloc.state.status == ProductsStatus.submitting) return;
    if (bloc.state.workspaceReady) {
      await _openForm();
      return;
    }
    businessName.clear();
    final nameParts = widget.userName.trim().split(RegExp(r'\s+'));
    final firstName = nameParts.isEmpty || nameParts.first.isEmpty
        ? 'Anda'
        : nameParts.first;
    final nameHint = 'Contoh: Warung $firstName';
    final name = await showAppDialog<String>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: 'Nama usaha Anda',
        icon: Icons.storefront_outlined,
        message:
            'Nama usaha dipakai untuk mengelompokkan produk dan transaksi Anda.',
        content: TextField(
          controller: businessName,
          autofocus: true,
          maxLength: 120,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) {
              Navigator.pop(dialogContext, value.trim());
            }
          },
          decoration: InputDecoration(
            hintText: nameHint,
            filled: true,
            fillColor: const Color(0xFFF7FAF8),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 15,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFD7DADD)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFD7DADD)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
        actions: [
          AppDialogAction(
            label: 'Nanti',
            onPressed: () => Navigator.pop(dialogContext),
          ),
          AppDialogAction(
            label: 'Lanjut',
            primary: true,
            onPressed: () {
              final value = businessName.text.trim();
              if (value.isNotEmpty) Navigator.pop(dialogContext, value);
            },
          ),
        ],
      ),
    );
    if (!mounted || name == null) return;
    openFormAfterWorkspace = true;
    bloc.add(WorkspaceSubmitted(name));
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<ProductsBloc, ProductsState>(
    listener: (context, state) {
      if (openFormAfterWorkspace &&
          state.status == ProductsStatus.ready &&
          state.workspaceReady) {
        openFormAfterWorkspace = false;
        _openForm();
      }
      if (state.status == ProductsStatus.failure &&
          state.workspaceKnown &&
          state.error != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(state.error!)));
      }
    },
    builder: (context, state) => Column(
      children: [
        AppScrollAwareHeader(
          controller: _scrollController,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: widget.onBack,
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text('Produk', style: appHeaderTitleStyle),
                    ),
                    SetupTourAnchor(
                      id: 'entry-product',
                      child: InkWell(
                        onTap:
                            !state.workspaceKnown ||
                                state.status == ProductsStatus.submitting
                            ? null
                            : _addProduct,
                        borderRadius: BorderRadius.circular(30),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: .18),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.add,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
                child: TextField(
                  controller: search,
                  onChanged: _search,
                  decoration: InputDecoration(
                    hintText: 'Cari produk...',
                    prefixIcon: const Icon(Icons.search, size: 28),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: Color(0xFFE2E3E5)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: Color(0xFFE2E3E5)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(child: _body(state)),
      ],
    ),
  );
  Widget _body(ProductsState state) {
    if ((state.status == ProductsStatus.loading ||
            state.status == ProductsStatus.initial) &&
        state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.status == ProductsStatus.failure &&
        !state.workspaceKnown &&
        state.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(state.error ?? 'Produk belum dapat dimuat.'),
            TextButton(
              onPressed: () => context.read<ProductsBloc>().add(
                ProductsRequested(search: search.text.trim()),
              ),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }
    if (!state.workspaceReady && state.workspaceKnown) {
      return _emptyProducts(
        searching: false,
        busy: state.status == ProductsStatus.submitting,
      );
    }
    if (state.status == ProductsStatus.failure && state.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(state.error ?? 'Produk belum dapat dimuat.'),
            TextButton(
              onPressed: () => context.read<ProductsBloc>().add(
                ProductsRequested(search: search.text.trim()),
              ),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }
    if (state.items.isEmpty) {
      return _emptyProducts(searching: search.text.trim().isNotEmpty);
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        itemCount: state.items.length + (state.page * 20 < state.total ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= state.items.length) {
            return TextButton(
              onPressed: () => context.read<ProductsBloc>().add(
                ProductsRequested(
                  search: search.text.trim(),
                  page: state.page + 1,
                ),
              ),
              child: const Text('Muat berikutnya'),
            );
          }
          final product = state.items[index];
          return Column(
            children: [
              InkWell(
                onTap: () => _openForm(product),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  child: Row(
                    children: [
                      _ProductPhoto(
                        product: product,
                        repository: widget.repository,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'SKU: ${product.sku ?? '—'}',
                              style: const TextStyle(
                                color: Color(0xFF65676B),
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              'Stok: ${product.stock} ${product.unit}',
                              style: const TextStyle(
                                color: Color(0xFF65676B),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (product.referencePrice != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF2D0),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _rupiah(product.referencePrice!),
                            style: const TextStyle(
                              color: Color(0xFF7C460B),
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE7E8E9)),
            ],
          );
        },
      ),
    );
  }

  Widget _emptyProducts({
    required bool searching,
    bool busy = false,
  }) => LayoutBuilder(
    builder: (context, viewport) => RefreshIndicator(
      onRefresh: _refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: viewport.maxHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppEmptyIllustration(
                    asset: AppAssets.emptyProduct,
                    semanticLabel: 'Kotak produk kosong',
                  ),
                  const SizedBox(height: 18),
                  Text(
                    searching ? 'Produk tidak ditemukan' : 'Belum Ada Produk',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF202126),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 310),
                    child: Text(
                      searching
                          ? 'Coba kata kunci lain untuk menemukan produk.'
                          : 'Tambah produk terlebih dahulu untuk mulai mencatat penitipan.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.35,
                        color: Color(0xFF55575B),
                      ),
                    ),
                  ),
                  if (!searching) ...[
                    const SizedBox(height: 24),
                    SizedBox(
                      width: 240,
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: busy ? null : _addProduct,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF069B2D),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 3,
                        ),
                        icon: const Icon(Icons.add, size: 26),
                        label: const Text(
                          'Tambah Produk',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> _refresh() async {
    final bloc = context.read<ProductsBloc>();
    bloc.add(ProductsRequested(search: search.text.trim()));
    await bloc.stream.firstWhere(
      (s) =>
          s.status == ProductsStatus.ready ||
          s.status == ProductsStatus.failure,
    );
  }
}

class _ProductPhoto extends StatefulWidget {
  final Product product;
  final ProductsRepository repository;
  const _ProductPhoto({required this.product, required this.repository});
  @override
  State<_ProductPhoto> createState() => _ProductPhotoState();
}

class _ProductPhotoState extends State<_ProductPhoto> {
  Future<Uint8List>? image;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _ProductPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.id != widget.product.id ||
        oldWidget.product.hasPhoto != widget.product.hasPhoto) {
      _load();
    }
  }

  void _load() {
    image = widget.product.hasPhoto
        ? widget.repository.photo(widget.product.id)
        : null;
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(13),
    child: SizedBox(
      width: 72,
      height: 72,
      child: image == null
          ? _fallback()
          : FutureBuilder<Uint8List>(
              future: image,
              builder: (_, snapshot) => snapshot.hasData
                  ? Image.memory(snapshot.data!, fit: BoxFit.cover)
                  : _fallback(),
            ),
    ),
  );
  Widget _fallback() => Container(
    color: const Color(0xFFE9F8EA),
    child: const Icon(Icons.view_in_ar_outlined, color: AppColors.primary),
  );
}

String _rupiah(int value) {
  final text = value.toString();
  return 'Rp${text.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
}
