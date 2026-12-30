import 'package:flutter/material.dart';
import '../../utils/color.dart';

class AppEmptyIllustration extends StatelessWidget {
  final String asset;
  final String? semanticLabel;

  const AppEmptyIllustration({
    super.key,
    required this.asset,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 270),
      child: AspectRatio(
        aspectRatio: 1.35,
        child: Image.asset(
          asset,
          fit: BoxFit.contain,
          semanticLabel: semanticLabel,
        ),
      ),
    ),
  );
}

class AppEmptyState extends StatelessWidget {
  final String asset;
  final String title;
  final String description;
  final String? semanticLabel;
  final Widget? action;

  const AppEmptyState({
    super.key,
    required this.asset,
    required this.title,
    required this.description,
    this.semanticLabel,
    this.action,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, viewport) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: viewport.maxHeight),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppEmptyIllustration(
                  asset: asset,
                  semanticLabel: semanticLabel,
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Text(
                    description,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                ),
                if (action != null) ...[const SizedBox(height: 24), action!],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
