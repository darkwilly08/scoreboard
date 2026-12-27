import 'package:anotador/constants/const_variables.dart';
import 'package:anotador/design_system/tokens.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/in_game/menu/choice.dart';
import 'package:anotador/widgets/in_game/menu/choice_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Material 3 overflow menu for live matches.
class InGamePopupMenu extends StatelessWidget {
  const InGamePopupMenu({
    super.key,
    required this.callback,
    this.skip = 0,
  });

  final ValueChanged<Choice> callback;
  final int skip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final visibleChoices = AppConstants.choices.skip(skip).toList();

    return PopupMenuButton<Choice>(
      tooltip: l10n.more_settings,
      icon: Icon(
        LucideIcons.ellipsisVertical,
        size: 20,
        color: scheme.onSurface,
      ),
      constraints: const BoxConstraints(minWidth: 196),
      position: PopupMenuPosition.under,
      elevation: 3,
      color: isDark
          ? scheme.surfaceContainerHigh
          : scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.card,
        side: BorderSide(
          color: scheme.outlineVariant.withValues(alpha: isDark ? 0.6 : 0.8),
        ),
      ),
      onSelected: (Choice choice) {
        HapticFeedback.selectionClick();
        callback(choice);
      },
      itemBuilder: (BuildContext context) {
        final entries = <PopupMenuEntry<Choice>>[];
        for (var i = 0; i < visibleChoices.length; i++) {
          final choice = visibleChoices[i];
          if (choice.type == Choice.exit && entries.isNotEmpty) {
            entries.add(const PopupMenuDivider(height: 1));
          }
          entries.add(
            PopupMenuItem<Choice>(
              value: choice,
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: ChoiceCard(choice: choice),
            ),
          );
        }
        return entries;
      },
    );
  }
}
