import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/errors/app_failure.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_swipe_tab_bar.dart';
import '../../../utils/app_assets.dart';
import '../../../utils/color.dart';
import '../../more/presentation/widgets/more_components.dart';
import '../../products/domain/repositories/products_repository.dart';
import '../../stores/domain/store.dart';
import '../domain/inspection.dart';
import '../domain/repositories/inspection_receipt_files.dart';
import 'inspection_receipt_export_bloc.dart';
import 'inspections_bloc.dart';
import 'inspections_event.dart';
import 'inspections_state.dart';
import 'widgets/inspection_components.dart';
import 'widgets/inspection_receipt_sheet.dart';
import 'widgets/return_receive_sheet.dart';
import 'widgets/inspection_product_photo.dart';

class InspectionsPage extends StatefulWidget {
  final InspectionMode mode;
  final String? storeId, storeName;
  final ProductsRepository productsRepository;
  final InspectionsRepository repository;
  final InspectionReceiptFiles receiptFiles;
  final StoresRepository storesRepository;
  const InspectionsPage({
    super.key,
    required this.mode,
    required this.productsRepository,
    required this.repository,
    required this.receiptFiles,
    required this.storesRepository,
    this.storeId,
    this.storeName,
  });
  @override
  State<InspectionsPage> createState() => _InspectionsPageState();
}

class _InspectionsPageState extends State<InspectionsPage>
    with SingleTickerProviderStateMixin {
  late final TabController tabs = TabController(
    length: widget.mode == InspectionMode.withdrawal ? 4 : 2,
    vsync: this,
  );
  final search = TextEditingController();
  final Map<String, Future<Uint8List>> _storePhotos = {};
  Timer? debounce;
  String? receiptLoadingId;
  bool get withdrawal => widget.mode == InspectionMode.withdrawal;
  bool get stores => !withdrawal && widget.storeId == null;
  bool get showSalesTabs => !withdrawal && widget.storeId == null;
  InspectionQuery get query => InspectionQuery(
    view: !withdrawal && widget.storeId == null && tabs.index == 1
        ? InspectionListView.completed
        : stores
        ? InspectionListView.stores
        : withdrawal && tabs.index == 3
        ? InspectionListView.returns
        : InspectionListView.batches,
    storeId: widget.storeId,
    expiry: withdrawal
        ? [
            ExpiryFilter.tomorrow,
            ExpiryFilter.today,
            ExpiryFilter.overdue,
            ExpiryFilter.all,
          ][tabs.index]
        : ExpiryFilter.all,
    search: search.text.trim(),
  );
  void load() {
    if (mounted) {
      context.read<InspectionsBloc>().add(InspectionsRequested(query));
    }
  }

  @override
  void initState() {
    super.initState();
    tabs.addListener(_onTab);
    load();
  }

  void _onTab() {
    if (tabs.indexIsChanging) return;
    final current = context.read<InspectionsBloc>().state.query;
    if (current.expiry != query.expiry || current.view != query.view) {
      load();
    }
  }

  @override
  void dispose() {
    debounce?.cancel();
    tabs.removeListener(_onTab);
    tabs.dispose();
    search.dispose();
    super.dispose();
  }

  Future<void> edit(InspectionBatch batch) async {
    final changed = await context.push<bool>(
      '/inspections/batches/${Uri.encodeComponent(batch.id)}?mode=${widget.mode.name}',
    );
    if (changed == true && mounted) load();
  }

  Future<void> receive(InspectionReturn item) async {
    final choice = await showModalBottomSheet<ReturnReceiveChoice>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ReturnReceiveSheet(item: item),
    );
    if (choice != null && mounted) {
      context.read<InspectionsBloc>().add(
        InspectionReturnReceived(
          item.id,
          discard: choice.discard,
          reason: choice.reason,
        ),
      );
    }
  }

  Future<void> _openReceipt(InspectionHistoryEntry entry) async {
    if (receiptLoadingId != null) return;
    setState(() => receiptLoadingId = entry.id);
    try {
      final receipt = await widget.repository.receipt(entry.id);
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => BlocProvider(
          create: (_) =>
              InspectionReceiptExportBloc(widget.receiptFiles, receipt),
          child: InspectionReceiptSheet(receipt: receipt),
        ),
      );
    } on AppFailure catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Struk belum dapat dimuat. Silakan coba lagi.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => receiptLoadingId = null);
    }
  }

  @override
  Widget build(BuildContext context) => MoreScaffold(
    title: withdrawal ? 'Penarikan Produk' : widget.storeName ?? 'Penjualan',
    child: BlocConsumer<InspectionsBloc, InspectionsState>(
      listener: (context, state) {
        final message = state.notice ?? state.error;
        if (message != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (context, state) => Column(
        children: [
          if (withdrawal || showSalesTabs)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: AppSwipeTabBar(
                controller: tabs,
                labels: withdrawal
                    ? const ['H-1', 'Hari Ini', 'Lewat', 'Penerimaan']
                    : const ['Semua', 'Selesai'],
              ),
            ),
          if (!withdrawal || tabs.index != 3)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: TextField(
                controller: search,
                maxLength: 100,
                onChanged: (_) {
                  debounce?.cancel();
                  debounce = Timer(const Duration(milliseconds: 350), load);
                },
                decoration: InputDecoration(
                  counterText: '',
                  hintText: stores
                      ? 'Cari mitra toko...'
                      : 'Cari produk atau toko...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.muted,
                  ),
                  filled: true,
                  fillColor: AppColors.background,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 13,
                    horizontal: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
            ),
          Expanded(
            child: withdrawal || showSalesTabs
                ? TabBarView(
                    controller: tabs,
                    children: List.generate(
                      tabs.length,
                      (index) => _body(state, index),
                    ),
                  )
                : _body(state, null),
          ),
        ],
      ),
    ),
  );
  Widget _body(InspectionsState state, int? index) {
    if (index != null && index != tabs.index ||
        state.query.view != query.view ||
        state.query.expiry != query.expiry ||
        state.status == InspectionsStatus.loading ||
        state.status == InspectionsStatus.initial) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (state.status == InspectionsStatus.failure) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                color: AppColors.muted,
                size: 40,
              ),
              const SizedBox(height: 12),
              Text(
                state.error ?? 'Data belum dapat dimuat.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              InspectionAction(label: 'Coba Lagi', onTap: load),
            ],
          ),
        ),
      );
    }
    if (state.data.length == 0) {
      return AppEmptyState(
        asset: AppAssets.emptyGeneral,
        title: state.query.view == InspectionListView.completed
            ? 'Belum Ada Riwayat Penjualan'
            : stores
            ? 'Belum Ada Titipan Aktif'
            : index == 3
            ? 'Belum Ada Barang Kembali'
            : 'Tidak Ada Batch di Daftar Ini',
        description: !state.data.workspaceReady
            ? 'Siapkan profil usaha dan penitipan pertama untuk mulai pengecekan.'
            : state.query.view == InspectionListView.completed
            ? 'Pengecekan yang selesai akan tampil di sini dan struknya dapat dicetak ulang.'
            : stores
            ? 'Toko dengan barang yang masih dititipkan akan muncul di sini.'
            : index == 3
            ? 'Barang yang dibawa pulang akan menunggu konfirmasi penerimaan di sini.'
            : 'Coba ganti tab atau pencarian untuk melihat batch lainnya.',
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        final bloc = context.read<InspectionsBloc>();
        final done = bloc.stream.firstWhere(
          (s) =>
              s.status == InspectionsStatus.ready ||
              s.status == InspectionsStatus.failure,
        );
        load();
        await done;
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Text(
            '${state.data.total} ${state.query.view == InspectionListView.completed
                ? 'riwayat'
                : stores
                ? 'toko'
                : index == 3
                ? 'barang kembali'
                : 'batch aktif'}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          for (final store in state.data.stores) _store(store),
          for (final batch in state.data.batches) _batch(batch),
          for (final item in state.data.returns) _returnItem(item, state),
          for (final entry in state.data.history) _history(entry),
          if (state.data.length < state.data.total)
            TextButton(
              onPressed: state.loadingMore
                  ? null
                  : () => context.read<InspectionsBloc>().add(
                      const InspectionsMoreRequested(),
                    ),
              child: Text(
                state.loadingMore ? 'Memuat...' : 'Muat Lebih Banyak',
              ),
            ),
        ],
      ),
    );
  }

  Widget _photo(String? productId) => InspectionProductPhoto(
    productId: productId,
    repository: widget.productsRepository,
  );

  Widget _listRow({required Widget child, VoidCallback? onTap}) => Column(
    children: [
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: child,
        ),
      ),
      const Divider(height: 1, color: AppColors.border),
    ],
  );

  Widget _store(InspectionStore store) => _listRow(
    onTap: () async {
      await context.push(
        '/inspections?mode=sales&storeId=${Uri.encodeQueryComponent(store.id)}&storeName=${Uri.encodeQueryComponent(store.name)}',
      );
      if (mounted) load();
    },
    child: Row(
      children: [
        _storePhotoView(store.id, store.hasPhoto),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(store.name, style: _rowTitle),
              const SizedBox(height: 5),
              Text(
                '${store.batches} batch · ${store.quantity} unit masih dititipkan',
                style: _rowSubtitle,
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
      ],
    ),
  );

  static const _rowTitle = TextStyle(
    color: Colors.black,
    fontSize: 16,
    fontWeight: FontWeight.w800,
  );
  static const _rowSubtitle = TextStyle(color: AppColors.muted, fontSize: 12);

  Widget _batch(InspectionBatch batch) {
    final color = batch.expired
        ? AppColors.danger
        : batch.daysLeft <= 1
        ? AppColors.menuGold
        : AppColors.primary;
    final due = batch.expired
        ? 'Lewat ${-batch.daysLeft} hari'
        : batch.daysLeft == 0
        ? 'Hari ini'
        : batch.daysLeft == 1
        ? 'H-1'
        : '${batch.daysLeft} hari lagi';
    return _listRow(
      onTap: () => edit(batch),
      child: Row(
        children: [
          _photo(batch.hasPhoto ? batch.productId : null),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(batch.name, style: _rowTitle),
                const SizedBox(height: 4),
                Text(batch.storeName, style: _rowSubtitle),
                const SizedBox(height: 6),
                Text(
                  '${batch.available} ${batch.unit} · ${inspectionMoney(batch.unitPrice)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Kedaluwarsa ${inspectionDate(batch.expiryDate)} · $due',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }

  Widget _returnItem(InspectionReturn item, InspectionsState state) => _listRow(
    onTap: state.receivingId == null ? () => receive(item) : null,
    child: Row(
      children: [
        _photo(item.hasPhoto ? item.productId : null),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.name, style: _rowTitle),
              const SizedBox(height: 4),
              Text(item.storeName, style: _rowSubtitle),
              const SizedBox(height: 4),
              Text(
                '${item.quantity} ${item.unit} · ${item.inspectionId}',
                style: _rowSubtitle,
              ),
            ],
          ),
        ),
        state.receivingId == item.id
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
      ],
    ),
  );

  Widget _storePhotoView(String storeId, bool hasPhoto) {
    final future = hasPhoto
        ? _storePhotos.putIfAbsent(
            storeId,
            () => widget.storesRepository.photo(storeId),
          )
        : null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: SizedBox(
        width: 44,
        height: 44,
        child: future == null
            ? _storePlaceholder()
            : FutureBuilder<Uint8List>(
                future: future,
                builder: (context, snapshot) => snapshot.hasData
                    ? Image.memory(
                        snapshot.data!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _storePlaceholder(),
                      )
                    : _storePlaceholder(),
              ),
      ),
    );
  }

  Widget _storePlaceholder() => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: const Color(0xFFF2F3EF),
      borderRadius: BorderRadius.circular(13),
    ),
    child: const Icon(Icons.store_rounded, color: Color(0xFF727A72), size: 24),
  );

  Widget _history(InspectionHistoryEntry entry) => _listRow(
    onTap: () => _openReceipt(entry),
    child: Row(
      children: [
        _storePhotoView(entry.storeId, entry.hasPhoto),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(entry.storeName, style: _rowTitle),
              const SizedBox(height: 4),
              Text(
                '${inspectionDate(entry.inspectionDate)} · ${entry.itemCount} produk',
                style: _rowSubtitle,
              ),
              const SizedBox(height: 4),
              Text(
                'Tagihan ${inspectionMoney(entry.totalBill)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        receiptLoadingId == entry.id
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
      ],
    ),
  );
}
