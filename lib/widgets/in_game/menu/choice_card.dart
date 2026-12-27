import 'package:anotador/design_system/tokens.dart';
import 'package:anotador/model/in_game/menu/choice.dart';
import 'package:anotador/utils/localization_helper.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Maps an in-game menu [Choice] type to its Material 3 Lucide icon.
IconData iconForChoice(Choice choice) {
  switch (choice.type) {
    case Choice.addTeam:
      return LucideIcons.userPlus;
    case Choice.restartMatch:
      return LucideIcons.rotateCcw;
    case Choice.goToSettings:
      return LucideIcons.settings;
    case Choice.exit:
      return LucideIcons.logOut;
    default:
      return choice.icon;
  }
}

/// Editorial menu row used inside [InGamePopupMenu].
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.choice,
  });

  final Choice choice;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDestructive = choice.type == Choice.exit;
    final label = LocalizationHelper.of(context).get(choice.title);

    final iconColor = isDestructive ? scheme.error : scheme.onSurfaceVariant;
    final textColor = isDestructive ? scheme.error : scheme.onSurface;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          iconForChoice(choice),
          size: 18,
          color: iconColor,
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
