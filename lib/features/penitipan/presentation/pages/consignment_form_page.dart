import 'package:flutter/material.dart';
import '../../../setup_guide/presentation/setup_tour.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../shared/widgets/app_date_picker.dart';
import '../../../../shared/widgets/app_search_dropdown.dart';
import '../../../../shared/widgets/app_scroll_aware_header.dart';
import '../../../../shared/widgets/app_system_ui.dart';
import '../../../../utils/color.dart';
import '../../../../utils/currency_input.dart';
import '../../../../utils/injector.dart';
import '../../../stores/domain/store.dart';
import '../../../stores/presentation/stores_bloc.dart';
import '../../../stores/presentation/stores_page.dart';
import '../../domain/entities/consignment.dart';
import '../../domain/repositories/consignments_repository.dart';
import '../bloc/consignments_bloc.dart';
import '../bloc/consignments_event.dart';
import '../bloc/consignments_state.dart';

class ConsignmentFormPage extends StatefulWidget {
  final ConsignmentsRepository repository;
  final ConsignmentDetail? draft;

  const ConsignmentFormPage({super.key, required this.repository, this.draft});

  @override
  State<ConsignmentFormPage> createState() => _ConsignmentFormPageState();
}

class _ConsignmentFormPageState extends State<ConsignmentFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _notes = TextEditingController();
  final _scrollController = ScrollController();
  final Map<String, int> _quantities = {};
  final Map<String, TextEditingController> _prices = {};
  final Map<String, Future<List<int>>> _photoRequests = {};
  String? _storeId;
  DateTime _consignmentDate = DateUtils.dateOnly(DateTime.now());
  String? _operationKey;
  bool _didChooseDefaultStore = false;

  @override
  void initState() {
    super.initState();
    final draft = widget.draft;
    if (draft != null) {
      _storeId = draft.storeId;
      _consignmentDate = DateUtils.dateOnly(draft.consignmentDate.toLocal());
      _notes.text = draft.notes ?? '';
      _didChooseDefaultStore = true;
      for (final item in draft.items) {
        _quantities[item.productId] = item.quantity;
        _prices[item.productId] = TextEditingController(
          text: RupiahInputFormatter.format(item.unitPrice),
        );
      }
    }
    context.read<ConsignmentsBloc>().add(
      ConsignmentOptionsRequested(storeId: _storeId, asOf: _consignmentDate),
    );
  }

  @override
  void dispose() {
    _notes.dispose();
    _scrollController.dispose();
    for (final controller in _prices.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _editChanged() => _operationKey = null;

  Future<void> _pickDate() async {
    final selected = await showAppDatePicker(
      context,
      title: 'Tanggal Penitipan',
      initialDate: _consignmentDate,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _consignmentDate = DateUtils.dateOnly(selected);
      _operationKey = null;
    });
    context.read<ConsignmentsBloc>().add(
      ConsignmentOptionsRequested(storeId: _storeId, asOf: _consignmentDate),
    );
  }

  Future<void> _addProduct(ConsignmentsState state) async {
    final available =
        (state.options?.products ?? const <ConsignmentProductOption>[])
            .where((item) => !_quantities.containsKey(item.id))
            .toList();
    if (available.isEmpty) {
      _notice('Tidak ada produk aktif lain yang dapat ditambahkan.');
      return;
    }
    final choice = await showModalBottomSheet<ConsignmentProductOption>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _ProductChoiceSheet(items: available),
    );
    if (choice == null || !mounted) return;
    setState(() {
      _quantities[choice.id] = 1;
      _prices[choice.id] = TextEditingController(
        text:
            choice.baseReferencePrice == null || choice.baseReferencePrice! < 1
            ? ''
            : RupiahInputFormatter.format(choice.baseReferencePrice!),
      );
      _operationKey = null;
    });
  }

  void _removeProduct(String productId) {
    setState(() {
      _quantities.remove(productId);
      _prices.remove(productId)?.dispose();
      _operationKey = null;
    });
  }

  int _priceValue(String id) =>
      RupiahInputFormatter.parse(_prices[id]?.text ?? '');
  int get _totalValue => _quantities.entries.fold(
    0,
    (sum, entry) => sum + entry.value * _priceValue(entry.key),
  );

  void _submit(bool confirm, ConsignmentsState state) {
    if (state.submitting || !_formKey.currentState!.validate()) return;
    if (_storeId == null) {
      _notice('Pilih mitra toko terlebih dahulu.');
      return;
    }
    if (_quantities.isEmpty) {
      _notice('Tambahkan minimal satu produk.');
      return;
    }
    final productOptions =
        state.options?.products ?? const <ConsignmentProductOption>[];
    final items = <ConsignmentLineInput>[];
    for (final entry in _quantities.entries) {
      ConsignmentProductOption? product;
      for (final option in productOptions) {
        if (option.id == entry.key) product = option;
      }
      if (product == null) {
        _notice('Produk berubah atau sudah tidak aktif. Muat ulang form.');
        return;
      }
      if (confirm && entry.value > product.stock) {
        _notice('Stok ${product.name} tidak mencukupi.');
        return;
      }
      if (product.productionDate == null || product.expiryDate == null) {
        _notice(
          'Lengkapi tanggal produksi dan kedaluwarsa ${product.name} di menu Produk.',
        );
        return;
      }
      if (_consignmentDate.isBefore(product.productionDate!) ||
          _consignmentDate.isAfter(product.expiryDate!)) {
        _notice('Tanggal penitipan di luar masa berlaku ${product.name}.');
        return;
      }
      items.add(
        ConsignmentLineInput(
          productId: product.id,
          quantity: entry.value,
          unitPrice: _priceValue(product.id),
        ),
      );
    }
    _operationKey ??=
        'consignment.create:${DateTime.now().microsecondsSinceEpoch}';
    context.read<ConsignmentsBloc>().add(
      ConsignmentSubmitted(
        input: ConsignmentInput(
          storeId: _storeId!,
          consignmentDate: _consignmentDate,
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          items: items,
        ),
        confirm: confirm,
        operationKey: _operationKey!,
        draftId: widget.draft?.id,
      ),
    );
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addStore() async {
    final store = await Navigator.of(context).push<Store>(
      MaterialPageRoute<Store>(
        builder: (_) => BlocProvider(
          create: (_) => getIt<StoresBloc>(),
          child: const StoreFormPage(),
        ),
      ),
    );
    if (store == null || !mounted) return;
    setState(() {
      _storeId = store.id;
      _didChooseDefaultStore = true;
      _operationKey = null;
    });
    context.read<ConsignmentsBloc>().add(
      ConsignmentOptionsRequested(storeId: store.id, asOf: _consignmentDate),
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: AppSystemUi.lightCanvas,
    child: BlocConsumer<ConsignmentsBloc, ConsignmentsState>(
      listener: (context, state) {
        if (state.options != null &&
            !_didChooseDefaultStore &&
            state.options!.stores.isNotEmpty) {
          _didChooseDefaultStore = true;
          setState(() => _storeId = state.options!.stores.first.id);
          context.read<ConsignmentsBloc>().add(
            ConsignmentOptionsRequested(
              storeId: _storeId,
              asOf: _consignmentDate,
            ),
          );
        }
        if (state.error != null && !state.optionsLoading) _notice(state.error!);
        if (state.submitted == true) {
          context.pop(
            ConsignmentFormResult(
              state.submittedId!,
              state.submittedConfirmed == true,
            ),
          );
        }
      },
      builder: (context, state) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              AppScrollAwareHeader(
                controller: _scrollController,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 18, 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: state.submitting
                            ? null
                            : () => context.pop(),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: AppColors.primary,
                        ),
                        tooltip: 'Kembali',
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.draft == null
                              ? 'Tambah Penitipan'
                              : 'Edit Draft Penitipan',
                          style: appHeaderTitleStyle,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: state.optionsLoading && state.options == null
                    ? const Center(child: CircularProgressIndicator())
                    : Form(
                        key: _formKey,
                        child: ListView(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(22, 4, 22, 20),
                          children: [
                            _label('Mitra Toko'),
                            if (state.optionsLoading)
                              const LinearProgressIndicator()
                            else if (state.options == null &&
                                state.error != null)
                              _InlineMessage(state.error!)
                            else if ((state.options?.stores ?? []).isEmpty)
                              _InlineMessage(
                                'Belum ada toko aktif. Tambahkan mitra toko untuk mulai mencatat penitipan.',
                              )
                            else
                              SetupTourAnchor(
                                id: 'form-consignment',
                                child:
                                    AppSearchDropdown<ConsignmentStoreOption>(
                                      value: _selectedStore(
                                        state.options!.stores,
                                      ),
                                      items: state.options!.stores,
                                      label: (item) => item.name,
                                      hint: 'Pilih Mitra Toko',
                                      onChanged: (item) {
                                        setState(() {
                                          _storeId = item.id;
                                          _operationKey = null;
                                        });
                                        context.read<ConsignmentsBloc>().add(
                                          ConsignmentOptionsRequested(
                                            storeId: item.id,
                                            asOf: _consignmentDate,
                                          ),
                                        );
                                      },
                                    ),
                              ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: state.submitting ? null : _addStore,
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Tambah Mitra Toko'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _label('Tanggal Penitipan'),
                            _editableDate(
                              _dateLabel(_consignmentDate),
                              _pickDate,
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Daftar Produk',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: state.optionsLoading
                                      ? null
                                      : () => _addProduct(state),
                                  icon: const Icon(Icons.add, size: 20),
                                  label: const Text('Tambah'),
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                            if (_quantities.isEmpty)
                              const _InlineMessage(
                                'Pilih produk untuk mengisi daftar penitipan.',
                              )
                            else
                              for (final entry in _quantities.entries)
                                _productRow(
                                  entry.key,
                                  entry.value,
                                  state.options?.products ?? const [],
                                ),
                            const SizedBox(height: 14),
                            _label('Catatan (Opsional)'),
                            TextFormField(
                              controller: _notes,
                              maxLength: 500,
                              maxLines: 2,
                              onChanged: (_) => _editChanged(),
                              decoration: _inputDecoration(
                                hint: 'Tambahkan catatan penitipan...',
                              ),
                            ),
                            const SizedBox(height: 10),
                            _totals(),
                            const SizedBox(height: 6),
                            const Text(
                              'ⓘ  Nilai barang titipan, bukan tagihan final.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
              _bottomActions(state),
            ],
          ),
        ),
      ),
    ),
  );

  ConsignmentStoreOption _selectedStore(List<ConsignmentStoreOption> stores) {
    for (final store in stores) {
      if (store.id == _storeId) return store;
    }
    return stores.first;
  }

  Widget _productRow(
    String id,
    int quantity,
    List<ConsignmentProductOption> products,
  ) {
    ConsignmentProductOption? product;
    for (final item in products) {
      if (item.id == id) product = item;
    }
    if (product == null) return const SizedBox.shrink();
    final option = product;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: const Color(0xFFFCFDFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5EAE6)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F5E9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: _productPhoto(option),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Stok tersedia: ${option.stock} ${option.unit}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              _quantityControl(id, quantity, option.stock),
              IconButton(
                onPressed: () => _removeProduct(id),
                icon: const Icon(Icons.close_rounded, size: 19),
                tooltip: 'Hapus produk',
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Harga titip / ${option.unit}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
              SizedBox(
                width: 140,
                child: TextFormField(
                  controller: _prices[id],
                  keyboardType: TextInputType.number,
                  inputFormatters: [RupiahInputFormatter()],
                  onChanged: (_) => setState(_editChanged),
                  validator: (value) =>
                      RupiahInputFormatter.parse(value ?? '') > 0
                      ? null
                      : 'Harga wajib diisi.',
                  decoration: _inputDecoration(hint: 'Contoh: 8.000').copyWith(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (option.baseReferencePrice != null &&
              option.baseReferencePrice! > 0)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Terisi dari harga dasar produk, dapat diubah.',
                style: TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ),
          if (option.baseReferencePrice == null ||
              option.baseReferencePrice! < 1)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Harga dasar produk belum diisi. Masukkan harga untuk transaksi ini.',
                style: TextStyle(fontSize: 10, color: Color(0xFFAA6500)),
              ),
            ),
          const Divider(height: 18, color: Color(0xffe4eae5)),
          _label('Tanggal Produksi'),
          _readOnlyDate(option.productionDate),
          const SizedBox(height: 8),
          _label('Tanggal Kedaluwarsa'),
          _readOnlyDate(option.expiryDate),
          if (option.productionDate == null || option.expiryDate == null)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'Lengkapi tanggal pada menu Produk terlebih dahulu.',
                style: TextStyle(fontSize: 11, color: Color(0xffaa6500)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _quantityControl(String id, int value, int stock) => Container(
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0xFFDCE3DD)),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _quantityButton(Icons.remove, () {
          if (value > 1) {
            setState(() {
              _quantities[id] = value - 1;
              _editChanged();
            });
          }
        }),
        Text(
          '$value',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        ),
        _quantityButton(Icons.add, () {
          if (value < stock) {
            setState(() {
              _quantities[id] = value + 1;
              _editChanged();
            });
          }
        }),
      ],
    ),
  );

  Widget _quantityButton(IconData icon, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: SizedBox(
      width: 29,
      height: 34,
      child: Icon(icon, size: 17, color: AppColors.primary),
    ),
  );

  Widget _productPhoto(ConsignmentProductOption product) {
    if (!product.hasPhoto) {
      return const Icon(
        Icons.local_drink_outlined,
        color: AppColors.primary,
        size: 30,
      );
    }
    final request = _photoRequests.putIfAbsent(
      product.id,
      () => widget.repository.photo(product.id),
    );
    return FutureBuilder<List<int>>(
      future: request,
      builder: (context, snapshot) => snapshot.hasData
          ? ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                Uint8List.fromList(snapshot.data!),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.local_drink_outlined,
                  color: AppColors.primary,
                  size: 30,
                ),
              ),
            )
          : const Icon(
              Icons.local_drink_outlined,
              color: AppColors.primary,
              size: 30,
            ),
    );
  }

  Widget _totals() => Column(
    children: [
      _totalRow(
        Icons.view_in_ar_outlined,
        'Total Produk',
        '${_quantities.length} produk',
      ),
      const Divider(height: 1),
      _totalRow(
        Icons.layers_outlined,
        'Total Unit',
        '${_quantities.values.fold<int>(0, (sum, qty) => sum + qty)} unit',
      ),
      const Divider(height: 1),
      _totalRow(Icons.sell_outlined, 'Nilai Barang', _rupiah(_totalValue)),
    ],
  );

  Widget _totalRow(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );

  Widget _bottomActions(ConsignmentsState state) => SafeArea(
    top: false,
    child: Container(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE7EBE8))),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: state.submitting || _quantities.isEmpty
                  ? null
                  : () => _submit(false, state),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary, width: 1.4),
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              child: state.submitting && state.submittedConfirmed == false
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'Simpan Draft',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
            ),
          ),
          const SizedBox(width: 10),
          SetupTourAnchor(
            id: 'save-consignment',
            child: Expanded(
              child: FilledButton(
                onPressed: state.submitting || _quantities.isEmpty
                    ? null
                    : () => _submit(true, state),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: state.submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Konfirmasi',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _editableDate(String label, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xffd9deda)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
          const Icon(
            Icons.calendar_month_outlined,
            size: 20,
            color: AppColors.primary,
          ),
        ],
      ),
    ),
  );

  Widget _readOnlyDate(DateTime? date) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
    decoration: BoxDecoration(
      color: const Color(0xfff4f7f4),
      border: Border.all(color: const Color(0xffe0e6e1)),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            date == null ? 'Belum diatur di produk' : _dateLabel(date),
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ),
        const Icon(Icons.lock_outline, size: 16, color: AppColors.muted),
      ],
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
    ),
  );

  InputDecoration _inputDecoration({String? hint}) => InputDecoration(
    hintText: hint,
    isDense: true,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFD9DEDA)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFD9DEDA)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
  );

  String _dateLabel(DateTime value) =>
      '${value.day} ${_months[value.month - 1]} ${value.year}';
  String _rupiah(int value) =>
      'Rp${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
}

class _ProductChoiceSheet extends StatelessWidget {
  final List<ConsignmentProductOption> items;
  const _ProductChoiceSheet({required this.items});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFFDDE2DE),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Tambah Produk',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        AppSearchDropdown<ConsignmentProductOption>(
          value: items.first,
          items: items,
          label: (item) => '${item.name} · stok ${item.stock} ${item.unit}',
          hint: 'Cari dan pilih produk',
          onChanged: (item) => Navigator.pop(context, item),
        ),
      ],
    ),
  );
}

class _InlineMessage extends StatelessWidget {
  final String message;
  const _InlineMessage(this.message);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFF7F9F6),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      message,
      style: const TextStyle(color: AppColors.muted, fontSize: 13),
    ),
  );
}
