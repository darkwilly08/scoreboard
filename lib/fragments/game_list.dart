import 'dart:math' as math;

import 'package:anotador/controllers/game_controller.dart';
import 'package:anotador/design_system/design_system.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/game.dart';
import 'package:anotador/model/generala_game.dart';
import 'package:anotador/model/truco_game.dart';
import 'package:anotador/routes/routes.dart';
import 'package:anotador/widgets/snackbars.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

class GameListScreen extends StatefulWidget {
  const GameListScreen({super.key});

  @override
  State<GameListScreen> createState() => _GameListScreenState();
}

class _GameListScreenState extends State<GameListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<GameController>().initGameList();
      }
    });
  }

  Future<void> _handleRefresh() async {
    final controller = context.read<GameController>();
    if (controller.games == null) {
      await controller.initGameList();
    } else {
      await controller.refreshStats();
    }
  }

  Future<void> _openNewGame() async {
    HapticFeedback.lightImpact();
    await Navigator.pushNamed(
      context,
      Routes.gameSettings,
      arguments: {'isNew': true},
    );
    if (!mounted) return;
    final controller = context.read<GameController>();
    if (controller.games != null) {
      await controller.refreshStats();
    }
  }

  Future<void> _openMatchPreparation(Game game) async {
    HapticFeedback.lightImpact();
    await Navigator.pushNamed(
      context,
      Routes.matchPreparation,
      arguments: game,
    );
    if (!mounted) return;
    final controller = context.read<GameController>();
    if (controller.games != null) {
      await controller.refreshStats();
    }
  }

  Future<void> _confirmDeleteGame(Game game) async {
    HapticFeedback.mediumImpact();
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: l10n.delete_game,
      message: l10n.delete_game_message(game.name),
      confirmLabel: l10n.delete,
      cancelLabel: l10n.cancel,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    await context.read<GameController>().deleteGame(game);
    if (!mounted) return;
    showSuccessSnackBar(context, l10n.game_deleted_success(game.name));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bottomPadding = MediaQuery.paddingOf(context).bottom + AppSpacing.lg;

    return RefreshIndicator.adaptive(
      onRefresh: _handleRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth >= 840
              ? (constraints.maxWidth - 760) / 2
              : AppSpacing.md;

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar.medium(
                pinned: true,
                title: Text(l10n.games),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: IconButton.filledTonal(
                      onPressed: _openNewGame,
                      tooltip: l10n.new_game,
                      icon: const Icon(LucideIcons.plus, size: 20),
                    ),
                  ),
                ],
              ),
              Consumer<GameController>(
                builder: (context, controller, _) {
                  final games = controller.games;

                  if (games == null) {
                    final extraHorizontal = math.max(
                      0.0,
                      horizontalPadding - AppSpacing.md,
                    );
                    return SliverFillRemaining(
                      hasScrollBody: true,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: extraHorizontal,
                        ),
                        child: const AppSkeletonCardList(
                          itemCount: 4,
                          itemHeight: 96,
                          showLeadingCircle: true,
                        ),
                      ),
                    );
                  }

                  if (games.isEmpty) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: AppEmptyState(
                        icon: LucideIcons.dices,
                        title: l10n.empty_list(l10n.games),
                        actionLabel: l10n.new_game,
                        actionIcon: LucideIcons.plus,
                        onAction: _openNewGame,
                      ),
                    );
                  }

                  final totalWon = games.fold<int>(
                    0,
                    (sum, game) => sum + game.won,
                  );
                  final totalLost = games.fold<int>(
                    0,
                    (sum, game) => sum + game.lost,
                  );
                  final totalPlayed = totalWon + totalLost;

                  return SliverMainAxisGroup(
                    slivers: [
                      if (totalPlayed > 0)
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            horizontalPadding,
                            AppSpacing.xs,
                            horizontalPadding,
                            AppSpacing.sm,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: _GamesSummaryStrip(
                              totalWon: totalWon,
                              totalLost: totalLost,
                            ),
                          ),
                        ),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          totalPlayed > 0 ? AppSpacing.xxs : AppSpacing.xs,
                          horizontalPadding,
                          bottomPadding,
                        ),
                        sliver: SliverList.separated(
                          itemCount: games.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, index) {
                            final game = games[index];
                            return AppStaggerItem(
                              key: ValueKey<Object>(game.id ?? game.name),
                              index: index,
                              child: _GameCard(
                                game: game,
                                onTap: () => _openMatchPreparation(game),
                                onLongPress: () => _confirmDeleteGame(game),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GamesSummaryStrip extends StatelessWidget {
  const _GamesSummaryStrip({
    required this.totalWon,
    required this.totalLost,
  });

  final int totalWon;
  final int totalLost;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = scheme.brightness == Brightness.dark;
    final totalPlayed = totalWon + totalLost;
    final winRate = totalPlayed > 0 ? totalWon / totalPlayed : 0.0;
    final winRatePercent = (winRate * 100).round();

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isDark ? scheme.surfaceContainer : scheme.surfaceContainerLow,
        borderRadius: AppRadius.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _RecordPill(
                      icon: LucideIcons.trophy,
                      value: '$totalWon',
                      backgroundColor: scheme.primaryContainer.withValues(
                        alpha: isDark ? 0.65 : 0.85,
                      ),
                      foregroundColor: scheme.onPrimaryContainer,
                    ),
                    _RecordPill(
                      icon: LucideIcons.x,
                      value: '$totalLost',
                      backgroundColor: totalLost > 0
                          ? scheme.errorContainer.withValues(
                              alpha: isDark ? 0.55 : 0.75,
                            )
                          : scheme.surfaceContainerHigh,
                      foregroundColor: totalLost > 0
                          ? scheme.onErrorContainer
                          : scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '$winRatePercent%',
                style: textTheme.titleMedium
                    ?.copyWith(color: scheme.primary)
                    .tabular,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          _WinRateBar(winRate: winRate),
        ],
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.game,
    required this.onTap,
    required this.onLongPress,
  });

  final Game game;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = scheme.brightness == Brightness.dark;

    final isTruco = game is TrucoGame;
    final isGenerala = game is GeneralaGame;
    final totalPlayed = game.won + game.lost;
    final winRate = totalPlayed > 0 ? game.won / totalPlayed : 0.0;

    final badgeBg = isTruco
        ? scheme.tertiaryContainer
        : isGenerala
            ? scheme.secondaryContainer
            : scheme.primaryContainer;
    final badgeFg = isTruco
        ? scheme.onTertiaryContainer
        : isGenerala
            ? scheme.onSecondaryContainer
            : scheme.onPrimaryContainer;
    final badgeIcon = isTruco
        ? LucideIcons.flame
        : isGenerala
            ? LucideIcons.dice5
            : LucideIcons.dices;

    final ruleLabel = _buildRuleLabel(game, l10n);

    return AppPressable(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: AppRadius.card,
      color:
          isDark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest,
      borderColor:
          scheme.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.65),
      semanticsLabel: game.name,
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    badgeIcon,
                    size: 22,
                    color: badgeFg,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        game.name,
                        style: textTheme.titleLarge,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Row(
                        children: [
                          Icon(
                            LucideIcons.target,
                            size: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: AppSpacing.xxs),
                          Expanded(
                            child: Text(
                              ruleLabel,
                              style: textTheme.bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant)
                                  .tabular,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    LucideIcons.chevronRight,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _RecordPill(
                  icon: LucideIcons.trophy,
                  value: '${game.won}',
                  backgroundColor: game.won > 0
                      ? scheme.primaryContainer.withValues(
                          alpha: isDark ? 0.6 : 0.8,
                        )
                      : scheme.surfaceContainerHigh,
                  foregroundColor: game.won > 0
                      ? scheme.onPrimaryContainer
                      : scheme.onSurfaceVariant,
                ),
                _RecordPill(
                  icon: LucideIcons.x,
                  value: '${game.lost}',
                  backgroundColor: game.lost > 0
                      ? scheme.errorContainer.withValues(
                          alpha: isDark ? 0.55 : 0.75,
                        )
                      : scheme.surfaceContainerHigh,
                  foregroundColor: game.lost > 0
                      ? scheme.onErrorContainer
                      : scheme.onSurfaceVariant,
                ),
              ],
            ),
            if (totalPlayed > 0) ...[
              const SizedBox(height: AppSpacing.sm),
              _WinRateBar(winRate: winRate),
            ],
          ],
        ),
      ),
    );
  }

  String _buildRuleLabel(Game game, AppLocalizations l10n) {
    if (game is GeneralaGame) {
      return l10n.generala_rule_summary;
    }
    if (game is TrucoGame) {
      if (game.twoHalves) {
        return '${game.targetScore} · ${l10n.bad_plus_good}';
      }
      return '${l10n.target_score}: ${game.targetScore}';
    }

    if (game.targetScoreWins) {
      return '${game.targetScore} · ${l10n.target_score_wins}';
    }

    return '${l10n.target_score}: ${game.targetScore}';
  }
}

class _RecordPill extends StatelessWidget {
  const _RecordPill({
    required this.icon,
    required this.value,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String value;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.chip,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: foregroundColor),
          const SizedBox(width: AppSpacing.xxs),
          Text(
            value,
            style: textTheme.labelMedium
                ?.copyWith(color: foregroundColor)
                .tabular,
          ),
        ],
      ),
    );
  }
}

class _WinRateBar extends StatelessWidget {
  const _WinRateBar({required this.winRate});

  final double winRate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final clamped = winRate.clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: AppRadius.chip,
      child: SizedBox(
        height: 3,
        child: ColoredBox(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: clamped,
              heightFactor: 1.0,
              child: ColoredBox(color: scheme.primary),
            ),
          ),
        ),
      ),
    );
  }
}
