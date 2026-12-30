import 'package:flutter/material.dart';

/// Text-only action with native button semantics and a 48dp touch target.
class PlainTextAction extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final TextStyle textStyle;

  const PlainTextAction({
    super.key,
    required this.label,
    required this.onPressed,
    required this.color,
    required this.textStyle,
  });

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: color,
      disabledForegroundColor: color.withValues(alpha: 0.5),
      backgroundColor: Colors.transparent,
      disabledBackgroundColor: Colors.transparent,
      overlayColor: Colors.transparent,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      minimumSize: const Size(48, 48),
      tapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      splashFactory: NoSplash.splashFactory,
      side: BorderSide.none,
      shape: const RoundedRectangleBorder(),
      textStyle: textStyle,
    ),
    child: Text(label),
  );
}
