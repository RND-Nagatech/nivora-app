import 'package:flutter/material.dart';
import '../../../setup_guide/presentation/setup_tour.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../shared/widgets/app_date_picker.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_scroll_aware_header.dart';
import '../../../../shared/widgets/app_search_dropdown.dart';
import '../../../../shared/widgets/app_system_ui.dart';
import '../../../../shared/widgets/rupiah_text_field.dart';
import '../../../../utils/color.dart';
import '../../../../utils/media_limits.dart';
import '../../../../utils/currency_input.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/products_repository.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import '../bloc/products_state.dart';

class ProductFormPage extends StatefulWidget {
  final Product? product;
  final ProductsRepository repository;
  const ProductFormPage({super.key, this.product, required this.repository});
  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final ScrollController _scrollController = ScrollController();
  final formKey = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.product?.name ?? '');
  late final sku = TextEditingController(text: widget.product?.sku ?? '');
  DateTime? productionDate;
  DateTime? expiryDate;
  late final stock = TextEditingController(
    text: widget.product?.stock.toString() ?? '',
  );
  late final price = TextEditingController(
    text: widget.product?.referencePrice == null
        ? ''
        : RupiahInputFormatter.format(widget.product!.referencePrice!),
  );
  late String unit = widget.product?.unit ?? 'pcs';
  Uint8List? photo;
  String? photoName;
  Future<Uint8List>? existingPhoto;
  @override
  void initState() {
    super.initState();
    final product = widget.product;
    productionDate = product?.productionDate;
    expiryDate = product?.expiryDate;
    if (product != null && product.hasPhoto) {
      existingPhoto = widget.repository.photo(product.id);
    }
  }

  @override
  void dispose() {
    name.dispose();
    sku.dispose();
    stock.dispose();
    price.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (selected == null) return;
      final extension = selected.name.toLowerCase().split('.').last;
      if (!['jpg', 'jpeg', 'png'].contains(extension) ||
          await selected.length() > maxMediaBytes(kDefaultMaxMediaMb)) {
        _notice('Pilih foto JPG/PNG maksimal $kDefaultMaxMediaMb MB.');
        return;
      }
      final bytes = await selected.readAsBytes();
      if (bytes.isEmpty) {
        _notice('Foto tidak dapat dibaca.');
        return;
      }
      if (!mounted) return;
      setState(() {
        photo = bytes;
        photoName = selected.name;
      });
    } catch (_) {
      _notice('Foto belum dapat dipilih. Coba lagi.');
    }
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _save() {
    if (!formKey.currentState!.validate()) return;
    final datesChanged =
        widget.product == null ||
        productionDate != widget.product?.productionDate ||
        expiryDate != widget.product?.expiryDate;
    if (productionDate == null ||
        expiryDate == null ||
        (datesChanged &&
            ProductShelfLife.daysBetween(productionDate!, expiryDate!) <
                ProductShelfLife.minDays)) {
      _notice('Tanggal kedaluwarsa minimal 3 hari setelah tanggal produksi.');
      return;
    }
    context.read<ProductsBloc>().add(
      ProductSubmitted(
        ProductInput(
          name: name.text.trim(),
          sku: sku.text.trim().isEmpty ? null : sku.text.trim(),
          unit: unit,
          productionDate: productionDate!,
          expiryDate: expiryDate!,
          datesChanged: datesChanged,
          initialStock: widget.product == null
              ? int.parse(stock.text)
              : widget.product!.stock,
          referencePrice: price.text.trim().isEmpty
              ? null
              : RupiahInputFormatter.parse(price.text),
        ),
        id: widget.product?.id,
        photo: photo,
        photoName: photoName,
      ),
    );
  }

  Future<void> _archive() async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: 'Arsipkan produk?',
        icon: Icons.view_in_ar_outlined,
        message:
            'Produk tidak dapat dipilih untuk penitipan baru. Riwayatnya tetap tersimpan.',
        actions: [
          AppDialogAction(
            label: 'Batal',
            onPressed: () => Navigator.pop(dialogContext, false),
          ),
          AppDialogAction(
            label: 'Arsipkan',
            destructive: true,
            onPressed: () => Navigator.pop(dialogContext, true),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      context.read<ProductsBloc>().add(ProductArchived(widget.product!.id));
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: AppSystemUi.lightCanvas,
    child: BlocListener<ProductsBloc, ProductsState>(
      listener: (context, state) {
        if (state.status == ProductsStatus.failure && state.error != null) {
          _notice(state.error!);
        }
        if (state.status == ProductsStatus.saved) {
          if (state.photoFailed) {
            _notice(
              'Produk tersimpan, tetapi foto belum terunggah. Buka produk untuk mencoba lagi.',
            );
          }
          context.pop(true);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              AppScrollAwareHeader(
                controller: _scrollController,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 18, 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => context.pop(false),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.product == null
                              ? 'Tambah Produk'
                              : 'Edit Produk',
                          style: appHeaderTitleStyle,
                        ),
                      ),
                      if (widget.product != null)
                        IconButton(
                          onPressed: _archive,
                          tooltip: 'Arsipkan produk',
                          icon: const Icon(Icons.archive_outlined),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Form(
                  key: formKey,
                  child: ScrollConfiguration(
                    behavior: ScrollBehavior().copyWith(overscroll: false),
                    child: ListView(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
                      children: [
                        Center(
                          child: InkWell(
                            onTap: _pickPhoto,
                            borderRadius: BorderRadius.circular(22),
                            child: Stack(
                              children: [
                                Container(
                                  width: 116,
                                  height: 116,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8FBE9),
                                    borderRadius: BorderRadius.circular(22),
                                  ),
                                  child: photo != null
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            22,
                                          ),
                                          child: Image.memory(
                                            photo!,
                                            fit: BoxFit.cover,
                                          ),
                                        )
                                      : existingPhoto != null
                                      ? FutureBuilder<Uint8List>(
                                          future: existingPhoto,
                                          builder: (_, snapshot) =>
                                              snapshot.hasData
                                              ? ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(22),
                                                  child: Image.memory(
                                                    snapshot.data!,
                                                    fit: BoxFit.cover,
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons.image_outlined,
                                                  color: AppColors.primary,
                                                  size: 54,
                                                ),
                                        )
                                      : const Icon(
                                          Icons.image_outlined,
                                          color: AppColors.primary,
                                          size: 54,
                                        ),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.add,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Center(
                          child: Text(
                            'Foto Produk',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Center(
                          child: Text(
                            'Unggah foto produk (jpg, png, maks. $kDefaultMaxMediaMb MB)',
                            style: TextStyle(
                              color: Color(0xFF66696D),
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        _label('Nama Produk *'),
                        SetupTourAnchor(
                          id: 'form-product',
                          child: _field(
                            name,
                            'Contoh: Es Cincau Original',
                            required: true,
                          ),
                        ),
                        _label('SKU (Opsional)'),
                        _field(sku, 'Masukkan kode SKU'),
                        _label('Satuan *'),
                        AppSearchDropdown<String>(
                          value: unit,
                          items: const ['pcs', 'box', 'botol', 'pack'],
                          label: (value) => value,
                          hint: 'Pilih satuan',
                          onChanged: (value) => setState(() => unit = value),
                        ),
                        _label('Tanggal Produksi *'),
                        _dateField(productionDate, false),
                        _label('Tanggal Kedaluwarsa *'),
                        _dateField(expiryDate, true),
                        const Padding(
                          padding: EdgeInsets.only(top: 5),
                          child: Text(
                            'Pilih minimal 3 hari setelah produksi. Tanggal ini otomatis ditampilkan pada penitipan.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF66696D),
                            ),
                          ),
                        ),
                        _label(
                          widget.product == null
                              ? 'Stok Awal *'
                              : 'Stok Saat Ini',
                        ),
                        _field(
                          stock,
                          'Contoh: 100',
                          required: true,
                          number: true,
                          suffix: unit,
                          enabled: widget.product == null,
                          min: 0,
                          max: 1000000000,
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Text(
                            widget.product == null
                                ? 'Stok awal dicatat sebagai penambahan stok'
                                : 'Perubahan stok dicatat lewat transaksi/mutasi stok.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF66696D),
                            ),
                          ),
                        ),
                        _label('Harga Dasar / Referensi (Opsional)'),
                        RupiahTextField(
                          controller: price,
                          hint: 'Contoh: 8.000',
                          min: 0,
                          max: 1000000000000,
                        ),
                        const Padding(
                          padding: EdgeInsets.only(top: 5),
                          child: Text(
                            'Menjadi harga awal saat menambah penitipan, dan dapat diubah.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF66696D),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 14),
                child: BlocBuilder<ProductsBloc, ProductsState>(
                  builder: (context, state) => SetupTourAnchor(
                    id: 'save-product',
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton(
                        onPressed: state.status == ProductsStatus.submitting
                            ? null
                            : _save,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: Text(
                          state.status == ProductsStatus.submitting
                              ? 'Menyimpan…'
                              : 'Simpan Produk',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  Future<void> _pickProductDate(bool isExpiry) async {
    if (isExpiry && productionDate == null) {
      _notice('Pilih tanggal produksi terlebih dahulu.');
      return;
    }
    DateTime plusDays(DateTime date, int days) =>
        DateTime(date.year, date.month, date.day + days);
    final first = isExpiry
        ? plusDays(productionDate!, ProductShelfLife.minDays)
        : DateTime(1900);
    // The API accepts four-digit calendar years.
    final last = isExpiry ? DateTime(9999, 12, 31) : DateTime(9999, 12, 28);
    final current = isExpiry ? expiryDate : productionDate;
    final initial = current ?? (isExpiry ? first : DateTime.now());
    final selected = await showAppDatePicker(
      context,
      title: isExpiry ? 'Tanggal Kedaluwarsa' : 'Tanggal Produksi',
      initialDate: initial.isBefore(first)
          ? first
          : initial.isAfter(last)
          ? last
          : initial,
      firstDate: first,
      lastDate: last,
    );
    if (!mounted || selected == null) return;
    setState(() {
      if (isExpiry) {
        expiryDate = selected;
      } else {
        productionDate = selected;
      }
    });
  }

  Widget _dateField(DateTime? date, bool isExpiry) => InkWell(
    onTap: () => _pickProductDate(isExpiry),
    borderRadius: BorderRadius.circular(12),
    child: InputDecorator(
      decoration: _decoration(
        isExpiry ? 'Pilih tanggal kedaluwarsa' : 'Pilih tanggal produksi',
      ).copyWith(suffixIcon: const Icon(Icons.calendar_month_outlined)),
      child: Text(
        date == null
            ? (isExpiry
                  ? 'Pilih tanggal kedaluwarsa'
                  : 'Pilih tanggal produksi')
            : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}',
        style: TextStyle(color: date == null ? AppColors.muted : null),
      ),
    ),
  );

  Widget _label(String value) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 20, 0, 7),
    child: Text(
      value,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
    ),
  );
  InputDecoration _decoration(String hint, {String? suffix, String? prefix}) =>
      InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
        prefixIcon: prefix == null
            ? null
            : Container(
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFFE9FAEB),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                  ),
                ),
                child: Text(
                  prefix,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
        prefixIconConstraints: prefix == null
            ? null
            : const BoxConstraints.tightFor(width: 68, height: 54),
        suffixIcon: suffix == null
            ? null
            : Container(
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFFE9FAEB),
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                child: Text(suffix),
              ),
        suffixIconConstraints: suffix == null
            ? null
            : const BoxConstraints.tightFor(width: 68, height: 54),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD7DADD)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD7DADD)),
        ),
      );
  Widget _field(
    TextEditingController controller,
    String hint, {
    bool required = false,
    bool number = false,
    String? suffix,
    String? prefix,
    bool enabled = true,
    int? min,
    int? max,
  }) => TextFormField(
    controller: controller,
    enabled: enabled,
    keyboardType: number ? TextInputType.number : TextInputType.text,
    inputFormatters: number ? [FilteringTextInputFormatter.digitsOnly] : null,
    decoration: _decoration(hint, suffix: suffix, prefix: prefix),
    validator: (value) {
      final text = (value ?? '').trim();
      if (required && text.isEmpty) return 'Bagian ini wajib diisi.';
      if (number && text.isNotEmpty) {
        final numberValue = int.tryParse(text);
        if (numberValue == null ||
            (min != null && numberValue < min) ||
            (max != null && numberValue > max)) {
          return 'Masukkan angka yang valid.';
        }
      }
      if (text.length > (controller == sku ? 64 : 120)) {
        return 'Teks terlalu panjang.';
      }
      return null;
    },
  );
}
