import 'package:flutter/material.dart';
import '../../../../utils/color.dart';
import '../../domain/inspection.dart';
import 'inspection_components.dart';

class ReturnReceiveChoice {
  final bool discard;
  final String? reason;
  const ReturnReceiveChoice(this.discard, this.reason);
}

class ReturnReceiveSheet extends StatefulWidget {
  final InspectionReturn item;
  const ReturnReceiveSheet({super.key, required this.item});
  @override
  State<ReturnReceiveSheet> createState() => _ReturnReceiveSheetState();
}

class _ReturnReceiveSheetState extends State<ReturnReceiveSheet> {
  late bool discard = !widget.item.canRestock;
  final reason = TextEditingController();
  String? error;
  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Widget option(bool value, IconData icon, String title, String subtitle) =>
      InkWell(
        onTap: () => setState(() => discard = value),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: discard == value
                ? value
                      ? const Color(0xFFFFF2F1)
                      : AppColors.softGreen
                : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: discard == value
                  ? value
                        ? AppColors.danger
                        : AppColors.primary
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: value ? AppColors.danger : AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                discard == value
                    ? Icons.check_circle_rounded
                    : Icons.circle_outlined,
                color: discard == value && value
                    ? AppColors.danger
                    : AppColors.primary,
                size: 22,
              ),
            ],
          ),
        ),
      );
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Terima Barang Kembali',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.black,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                tooltip: 'Tutup',
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${widget.item.name} · ${widget.item.quantity} ${widget.item.unit}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            widget.item.storeName,
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 18),
          if (widget.item.canRestock)
            option(
              false,
              Icons.view_in_ar_outlined,
              'Kembali ke stok',
              'Barang sudah diterima dan masih layak jual.',
            ),
          option(
            true,
            Icons.delete_outline_rounded,
            'Catat pemusnahan',
            'Barang rusak atau kedaluwarsa. Stok siap jual tidak bertambah.',
          ),
          if (!widget.item.canRestock)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Barang ini belum dapat masuk stok siap jual. Jika masih layak, tunda penerimaan dan periksa tanggal produk. Catat pemusnahan hanya jika sudah dilakukan.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.danger,
                  height: 1.5,
                ),
              ),
            ),
          if (discard) ...[
            TextField(
              controller: reason,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: 'Alasan pemusnahan',
                hintText: 'Contoh kedaluwarsa atau rusak',
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (error != null)
            Text(error!, style: const TextStyle(color: AppColors.danger)),
          const SizedBox(height: 12),
          InspectionAction(
            label: discard
                ? 'Konfirmasi Sudah Dimusnahkan'
                : 'Konfirmasi Sudah Diterima',
            destructive: discard,
            onTap: () {
              if (discard && reason.text.trim().length < 3) {
                setState(
                  () => error = 'Isi alasan pemusnahan minimal 3 karakter.',
                );
                return;
              }
              Navigator.pop(
                context,
                ReturnReceiveChoice(
                  discard,
                  discard ? reason.text.trim() : null,
                ),
              );
            },
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tunda Penerimaan'),
          ),
        ],
      ),
    ),
  );
}
