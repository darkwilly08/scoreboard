import 'package:anotador/design_system/tokens.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Standard M3 modal bottom sheet launcher with drag handle, safe area,
/// and keyboard-aware scrolling.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool isDismissible = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    isDismissible: isDismissible,
    useSafeArea: true,
    showDragHandle: true,
    builder: builder,
  );
}

/// Clean M3 modal bottom sheet for entering a single string or numeric value.
Future<String?> showAppInputSheet({
  required BuildContext context,
  required String title,
  String? subtitle,
  String? initialValue,
  String? hintText,
  bool isNumber = false,
  String? confirmLabel,
}) {
  return showAppBottomSheet<String>(
    context: context,
    builder: (ctx) => _AppInputSheetBody(
      title: title,
      subtitle: subtitle,
      initialValue: initialValue,
      hintText: hintText,
      isNumber: isNumber,
      confirmLabel: confirmLabel,
    ),
  );
}

class _AppInputSheetBody extends StatefulWidget {
  const _AppInputSheetBody({
    required this.title,
    this.subtitle,
    this.initialValue,
    this.hintText,
    required this.isNumber,
    this.confirmLabel,
  });

  final String title;
  final String? subtitle;
  final String? initialValue;
  final String? hintText;
  final bool isNumber;
  final String? confirmLabel;

  @override
  State<_AppInputSheetBody> createState() => _AppInputSheetBodyState();
}

class _AppInputSheetBodyState extends State<_AppInputSheetBody> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    HapticFeedback.lightImpact();
    Navigator.pop(context, _controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        bottomInset + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: textTheme.headlineSmall),
          if (widget.subtitle != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              widget.subtitle!,
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType:
                widget.isNumber ? TextInputType.number : TextInputType.text,
            textCapitalization: widget.isNumber
                ? TextCapitalization.none
                : TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            inputFormatters: widget.isNumber
                ? <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly]
                : null,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: widget.hintText ?? widget.title,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.cancel),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton(
                  onPressed: _submit,
                  child: Text(widget.confirmLabel ?? l10n.accept),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Clean M3 modal bottom sheet for single-choice selection.
Future<T?> showAppChoiceSheet<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  required List<T> items,
  required T? selected,
  String Function(T item)? labelBuilder,
}) {
  return showAppBottomSheet<T>(
    context: context,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;
      final textTheme = Theme.of(ctx).textTheme;
      final bottomPadding = MediaQuery.paddingOf(ctx).bottom;

      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.72,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            bottomPadding + AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Text(title, style: textTheme.headlineSmall),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.xxs),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                  child: Text(
                    subtitle,
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final isSelected = item == selected;
                    final label = labelBuilder != null
                        ? labelBuilder(item)
                        : item.toString();

                    return Material(
                      color: isSelected
                          ? scheme.primaryContainer
                          : scheme.surfaceContainer,
                      borderRadius: AppRadius.input,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          Navigator.pop(ctx, item);
                        },
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 52),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    label,
                                    style: textTheme.bodyLarge?.copyWith(
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w400,
                                      color: isSelected
                                          ? scheme.onPrimaryContainer
                                          : scheme.onSurface,
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  Icon(
                                    LucideIcons.check,
                                    size: 20,
                                    color: scheme.onPrimaryContainer,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Standard M3 confirmation dialog with strict single primary action hierarchy.
Future<bool?> showAppConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String? confirmLabel,
  String? cancelLabel,
  bool isDestructive = false,
  bool barrierDismissible = true,
}) {
  final l10n = AppLocalizations.of(context)!;
  final scheme = Theme.of(context).colorScheme;

  return showDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(cancelLabel ?? l10n.cancel),
        ),
        FilledButton(
          style: isDestructive
              ? FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                )
              : null,
          onPressed: () {
            if (isDestructive) {
              HapticFeedback.heavyImpact();
            } else {
              HapticFeedback.lightImpact();
            }
            Navigator.pop(ctx, true);
          },
          child: Text(confirmLabel ?? l10n.accept),
        ),
      ],
    ),
  );
}
