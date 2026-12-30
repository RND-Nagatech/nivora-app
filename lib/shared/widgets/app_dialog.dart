import 'package:flutter/material.dart';

import '../../utils/color.dart';

class AppDialogAction {
  final String label;
  final VoidCallback onPressed;
  final bool primary;
  final bool destructive;

  const AppDialogAction({
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.destructive = false,
  });
}

class AppDialog extends StatelessWidget {
  final String title;
  final String? message;
  final IconData? icon;
  final Widget? content;
  final List<AppDialogAction> actions;

  const AppDialog({
    super.key,
    required this.title,
    required this.actions,
    this.message,
    this.icon = Icons.info_outline_rounded,
    this.content,
  });

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null) ...[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 24),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: icon == null ? 0 : 8),
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (message != null) ...[
            const SizedBox(height: 10),
            Text(
              message!,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: Color(0xFF66696D),
              ),
            ),
          ],
          if (content != null) ...[const SizedBox(height: 16), content!],
          const SizedBox(height: 20),
          Row(
            children: [
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: _action(context, actions[i])),
              ],
            ],
          ),
        ],
      ),
    ),
  );

  Widget _action(BuildContext context, AppDialogAction action) {
    final foreground = action.destructive
        ? AppColors.danger
        : action.primary
        ? Colors.white
        : const Color(0xFF66696D);

    if (action.primary || action.destructive) {
      return FilledButton(
        onPressed: action.onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: action.destructive
              ? const Color(0xFFFFECEA)
              : AppColors.primary,
          foregroundColor: foreground,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: Text(
          action.label,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      );
    }

    return OutlinedButton(
      onPressed: action.onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: foreground,
        side: const BorderSide(color: Color(0xFFD7DADD)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      child: Text(
        action.label,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
  }
}

Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool dismissible = true,
}) => showDialog<T>(
  context: context,
  barrierDismissible: dismissible,
  barrierColor: Colors.black.withValues(alpha: .36),
  builder: builder,
);
