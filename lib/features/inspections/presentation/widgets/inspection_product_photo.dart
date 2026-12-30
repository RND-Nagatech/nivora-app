import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../utils/color.dart';
import '../../../products/domain/repositories/products_repository.dart';

class InspectionProductPhoto extends StatefulWidget {
  final String? productId;
  final ProductsRepository repository;
  const InspectionProductPhoto({
    super.key,
    required this.productId,
    required this.repository,
  });

  @override
  State<InspectionProductPhoto> createState() => _InspectionProductPhotoState();
}

class _InspectionProductPhotoState extends State<InspectionProductPhoto> {
  Future<Uint8List>? photo;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant InspectionProductPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productId != widget.productId ||
        oldWidget.repository != widget.repository) {
      _load();
    }
  }

  void _load() {
    final id = widget.productId;
    photo = id == null || id.isEmpty ? null : widget.repository.photo(id);
  }

  Widget _placeholder() => const ColoredBox(
    color: AppColors.background,
    child: Center(
      child: Text(
        'Tanpa foto',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.muted, fontSize: 10),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: SizedBox.square(
      dimension: 64,
      child: photo == null
          ? _placeholder()
          : FutureBuilder<Uint8List>(
              future: photo,
              builder: (context, snapshot) => snapshot.hasData
                  ? Image.memory(
                      snapshot.data!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _placeholder(),
                    )
                  : _placeholder(),
            ),
    ),
  );
}
