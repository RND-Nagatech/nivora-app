import 'package:flutter/material.dart';
import 'splashscreen_style.dart';

class SplashscreenFooter extends StatelessWidget {
  final int currentPage;
  final int pageCount;
  final String actionLabel;
  final VoidCallback? onContinue;
  final String? skipLabel;
  final VoidCallback? onSkip;

  const SplashscreenFooter({
    super.key,
    required this.currentPage,
    required this.pageCount,
    required this.actionLabel,
    required this.onContinue,
    this.skipLabel,
    this.onSkip,
  });

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        label: 'Halaman ${currentPage + 1} dari $pageCount',
        child: ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              pageCount,
              (index) => Container(
                key: ValueKey('splashscreen-dot-$index'),
                width: 10,
                height: 10,
                margin: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: index == currentPage
                      ? SplashscreenStyle.green
                      : SplashscreenStyle.inactiveDot,
                ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 28),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: SplashscreenStyle.actionGradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A159B34),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: FilledButton(
          key: ValueKey(
            currentPage == 0
                ? 'splashscreen-start'
                : 'splashscreen-next-${currentPage + 1}',
          ),
          onPressed: onContinue,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white70,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            minimumSize: const Size.fromHeight(56),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            textStyle: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          child: Text(actionLabel),
        ),
      ),
      if (skipLabel != null) ...[
        const SizedBox(height: 12),
        TextButton(
          key: const ValueKey('splashscreen-skip'),
          onPressed: onSkip,
          style: TextButton.styleFrom(
            foregroundColor: SplashscreenStyle.description,
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
            textStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          child: Text(skipLabel!),
        ),
      ],
    ],
  );
}
