import 'package:flutter/material.dart';
import '../../../../utils/color.dart';
import '../../domain/inspection.dart';
import 'inspection_components.dart';

class InspectionReviewSheet extends StatelessWidget {
  final InspectionBatch batch;
  final InspectionAllocation allocation;
  const InspectionReviewSheet({
    super.key,
    required this.batch,
    required this.allocation,
  });
  Widget row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: AppColors.muted)),
        ),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
          const SizedBox(height: 22),
          const Text(
            'Tinjau Pengecekan',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '${batch.storeName} · ${batch.name}',
            style: const TextStyle(color: AppColors.muted, height: 1.5),
          ),
          const SizedBox(height: 20),
          InspectionPanel(
            child: Column(
              children: [
                row(
                  'Saldo sebelum pengecekan',
                  '${batch.available} ${batch.unit}',
                ),
                const Divider(color: AppColors.border),
                row('Terjual', '${allocation.sold} ${batch.unit}'),
                row(
                  'Tetap di toko',
                  '${allocation.remaining(batch)} ${batch.unit}',
                ),
                row('Dibawa pulang', '${allocation.returned} ${batch.unit}'),
                row('Dimusnahkan', '${allocation.destroyed} ${batch.unit}'),
                if (allocation.destroyed > 0)
                  Text(
                    allocation.reason,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                if (allocation.variance > 0)
                  row('Selisih kurang', '${allocation.variance} ${batch.unit}'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          InspectionPanel(
            color: AppColors.softGreen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Penjualan dari barang terjual',
                  style: TextStyle(
                    color: AppColors.deepGreen,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  inspectionMoney(allocation.sold * batch.unitPrice),
                  style: const TextStyle(
                    color: AppColors.deepGreen,
                    fontWeight: FontWeight.w800,
                    fontSize: 27,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${allocation.sold} × ${inspectionMoney(batch.unitPrice)}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          if (allocation.returned > 0)
            const Padding(
              padding: EdgeInsets.only(top: 14),
              child: Text(
                'Barang dibawa pulang menunggu konfirmasi penerimaan fisik sebelum masuk stok siap jual.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
          if (allocation.destroyed > 0)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'Dengan mengonfirmasi, kamu mencatat bahwa pemusnahan barang sudah dilakukan.',
                style: TextStyle(
                  color: AppColors.danger,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
          const SizedBox(height: 22),
          InspectionAction(
            label: 'Konfirmasi & Simpan',
            onTap: () => Navigator.pop(context, true),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Periksa Lagi'),
          ),
        ],
      ),
    ),
  );
}
