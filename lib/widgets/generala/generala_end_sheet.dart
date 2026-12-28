import 'package:anotador/design_system/components/app_avatar.dart';
import 'package:anotador/design_system/components/app_sheets.dart';
import 'package:anotador/design_system/tokens.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/generala/generala_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

enum GeneralaEndAction {
  newMatch,
  keepPlaying,
  viewSheet,
}

/// Clean M3 modal bottom sheet celebrating either a Generala Servida or a
/// completed match, with ranked standings and zero-friction actions.
Future<GeneralaEndAction?> showGeneralaEndSheet({
  required BuildContext context,
  required GeneralaEndType type,
  required List<GeneralaStanding> standings,
}) {
  return showAppBottomSheet<GeneralaEndAction>(
    context: context,
    isDismissible: true,
    builder: (ctx) => _GeneralaEndSheetContent(
      type: type,
      standings: standings,
    ),
  );
}

class _GeneralaEndSheetContent extends StatelessWidget {
  const _GeneralaEndSheetContent({
    required this.type,
    required this.standings,
  });

  final GeneralaEndType type;
  final List<GeneralaStanding> standings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.82;

    final isServida = type == GeneralaEndType.servida;
    final winners = standings.where((s) => s.isWinner).toList(growable: false);
    final isTie = !isServida && winners.length > 1;
    final winnerName = winners.isNotEmpty ? winners.first.team.name : '';

    final badgeBg =
        isServida ? scheme.tertiaryContainer : scheme.primaryContainer;
    final badgeFg =
        isServida ? scheme.onTertiaryContainer : scheme.onPrimaryContainer;
    final accentColor = isServida ? scheme.tertiary : scheme.primary;

    final title =
        isServida ? l10n.generala_servida_title : l10n.generala_finished_title;
    final subtitle = isServida
        ? l10n.generala_servida_subtitle(winnerName)
        : (isTie
            ? l10n.generala_tie_subtitle
            : l10n.generala_winner_subtitle(winnerName));

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          bottomPadding + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  isServida ? LucideIcons.crown : LucideIcons.trophy,
                  size: 28,
                  color: badgeFg,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium?.copyWith(color: scheme.onSurface),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            for (var i = 0; i < standings.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.xs),
              _StandingRow(
                standing: standings[i],
                accentColor: accentColor,
                isServida: isServida,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context, GeneralaEndAction.newMatch);
              },
              icon: const Icon(LucideIcons.rotateCcw, size: 18),
              label: Text(
                isServida ? l10n.generala_new_game : l10n.generala_rematch,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            OutlinedButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                Navigator.pop(
                  context,
                  isServida
                      ? GeneralaEndAction.keepPlaying
                      : GeneralaEndAction.viewSheet,
                );
              },
              child: Text(
                isServida
                    ? l10n.generala_keep_playing
                    : l10n.generala_view_sheet,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StandingRow extends StatelessWidget {
  const _StandingRow({
    required this.standing,
    required this.accentColor,
    required this.isServida,
  });

  final GeneralaStanding standing;
  final Color accentColor;
  final bool isServida;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isWinner = standing.isWinner;

    final rowBg = isWinner
        ? (isServida
            ? scheme.tertiaryContainer.withValues(alpha: 0.5)
            : scheme.primaryContainer.withValues(alpha: 0.5))
        : scheme.surfaceContainer;

    final rankColor = isWinner ? accentColor : scheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: rowBg,
        borderRadius: AppRadius.input,
        border: isWinner
            ? Border.all(
                color: accentColor.withValues(alpha: 0.4),
                width: 1.2,
              )
            : null,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: isWinner
                ? Icon(
                    LucideIcons.crown,
                    size: 18,
                    color: rankColor,
                  )
                : Text(
                    '${standing.rank}',
                    textAlign: TextAlign.center,
                    style: textTheme.titleSmall?.tabular.copyWith(
                      color: rankColor,
                    ),
                  ),
          ),
          const SizedBox(width: AppSpacing.xs),
          AppAvatar(
            initial: standing.team.name,
            seedText: standing.team.name,
            size: 34,
            isHighlighted: isWinner,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              standing.team.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleSmall?.copyWith(
                color: scheme.onSurface,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '${standing.totalScore}',
            style: textTheme.titleLarge?.tabular.copyWith(
              color: isWinner ? accentColor : scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
