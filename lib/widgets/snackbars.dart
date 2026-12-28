import 'package:anotador/design_system/tokens.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Displays a floating M3 success snackbar using active theme tokens.
void showSuccessSnackBar(
  BuildContext context,
  String message, {
  Duration duration = const Duration(milliseconds: 2200),
}) {
  final scheme = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.primaryContainer,
        duration: duration,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        content: Row(
          children: [
            Icon(
              LucideIcons.circleCheck,
              size: 18,
              color: scheme.onPrimaryContainer,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
}

/// Displays a floating M3 error snackbar using active theme tokens.
void showErrorSnackBar(
  BuildContext context,
  String message, {
  Duration duration = const Duration(milliseconds: 3500),
}) {
  final scheme = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.errorContainer,
        duration: duration,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        content: Row(
          children: [
            Icon(
              LucideIcons.circleAlert,
              size: 18,
              color: scheme.onErrorContainer,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onErrorContainer,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
}

/// Displays a discreet floating Undo SnackBar after a quick-score auto-commit.
///
/// Always clears any existing snackbars so rapid commits never stack in queue.
void showQuickScoreUndoSnackBar(
  BuildContext context, {
  required String message,
  required String undoLabel,
  required VoidCallback onUndo,
  Duration duration = const Duration(seconds: 3),
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  final scheme = Theme.of(context).colorScheme;
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        duration: duration,
        persist: false,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        content: Text(
          message,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium?.tabular.copyWith(
                color: scheme.onInverseSurface,
                fontWeight: FontWeight.w700,
              ),
        ),
        action: SnackBarAction(
          label: undoLabel,
          textColor: scheme.inversePrimary,
          onPressed: onUndo,
        ),
      ),
    );
}

class SuccessSnackBar extends SnackBar {
  SuccessSnackBar(String message, {super.key, Duration? duration})
      : super(
          behavior: SnackBarBehavior.floating,
          content: Text(
            message,
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF0B7A5C),
          duration: duration ?? const Duration(milliseconds: 2200),
        );
}

class DangerSnackBar extends SnackBar {
  const DangerSnackBar(Widget content, {super.key})
      : super(
          behavior: SnackBarBehavior.floating,
          content: content,
          backgroundColor: const Color(0xFFC9372C),
          duration: const Duration(milliseconds: 3500),
        );
}
