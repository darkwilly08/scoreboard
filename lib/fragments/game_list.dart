import 'dart:math' as math;

import 'package:anotador/controllers/game_controller.dart';
import 'package:anotador/controllers/match_controller.dart';
import 'package:anotador/design_system/design_system.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/game.dart';
import 'package:anotador/model/game_type.dart';
import 'package:anotador/model/generala_game.dart';
import 'package:anotador/model/home_summary.dart';
import 'package:anotador/model/match.dart';
import 'package:anotador/model/truco_game.dart';
import 'package:anotador/routes/routes.dart';
import 'package:anotador/widgets/snackbars.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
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

  Future<void> _resumeOngoingMatch(Match ongoing) async {
    HapticFeedback.lightImpact();
    final gameController = context.read<GameController>();
    final matchController =
        Provider.of<MatchController?>(context, listen: false);
    if (matchController == null) {
      await _openMatchPreparation(ongoing.game);
      return;
    }

    await gameController.setSelected(ongoing.game);
    matchController.continueMatch(ongoing);
    if (!mounted) return;

    await Navigator.pushNamed(context, Routes.matchBoard);
    if (!mounted) return;
    if (gameController.games != null) {
      await gameController.refreshStats();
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
    final mediaPadding = MediaQuery.paddingOf(context);
    final topPadding = mediaPadding.top;
    final bottomPadding = mediaPadding.bottom + AppSpacing.lg;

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
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  topPadding + AppSpacing.md,
                  horizontalPadding,
                  AppSpacing.md,
                ),
                sliver: SliverToBoxAdapter(
                  child: _HomeHeader(title: l10n.title),
                ),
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
                          itemHeight: 80,
                          showLeadingCircle: true,
                        ),
                      ),
                    );
                  }

                  final ongoingMatch = controller.ongoingMatch;
                  final lastPlayDay = controller.lastPlayDaySummary;

                  if (games.isEmpty) {
                    return SliverMainAxisGroup(
                      slivers: [
                        if (ongoingMatch != null || lastPlayDay != null)
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              0,
                              horizontalPadding,
                              AppSpacing.md,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: _HomeHeroBanner(
                                ongoingMatch: ongoingMatch,
                                lastPlayDay: lastPlayDay,
                                onResumeMatch: _resumeOngoingMatch,
                              ),
                            ),
                          ),
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: AppEmptyState(
                            icon: LucideIcons.dices,
                            title: l10n.empty_list(l10n.games),
                            actionLabel: l10n.new_game,
                            actionIcon: LucideIcons.plus,
                            onAction: _openNewGame,
                          ),
                        ),
                      ],
                    );
                  }

                  return SliverMainAxisGroup(
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          0,
                          horizontalPadding,
                          AppSpacing.sm,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: _HomeHeroBanner(
                            ongoingMatch: ongoingMatch,
                            lastPlayDay: lastPlayDay,
                            onResumeMatch: _resumeOngoingMatch,
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          AppSpacing.xs,
                          horizontalPadding,
                          AppSpacing.xs,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: _GamesSectionHeader(
                            title: l10n.games,
                            newGameLabel: l10n.new_game,
                            onNewGame: _openNewGame,
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          0,
                          horizontalPadding,
                          bottomPadding,
                        ),
                        sliver: SliverList.separated(
                          itemCount: games.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.xs + 2),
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

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Text(
      title,
      style: textTheme.displaySmall,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _GamesSectionHeader extends StatelessWidget {
  const _GamesSectionHeader({
    required this.title,
    required this.newGameLabel,
    required this.onNewGame,
  });

  final String title;
  final String newGameLabel;
  final VoidCallback onNewGame;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            title.toUpperCase(),
            style: textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              letterSpacing: 0.9,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        TextButton.icon(
          onPressed: onNewGame,
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            minimumSize: const Size(48, 40),
            tapTargetSize: MaterialTapTargetSize.padded,
          ),
          icon: const Icon(LucideIcons.plus, size: 16),
          label: Text(newGameLabel),
        ),
      ],
    );
  }
}

class _HomeHeroBanner extends StatelessWidget {
  const _HomeHeroBanner({
    required this.ongoingMatch,
    required this.lastPlayDay,
    required this.onResumeMatch,
  });

  final Match? ongoingMatch;
  final LastPlayDaySummary? lastPlayDay;
  final ValueChanged<Match> onResumeMatch;

  @override
  Widget build(BuildContext context) {
    final Widget child;
    if (ongoingMatch != null) {
      child = _OngoingMatchHero(
        key: ValueKey<String>('hero-ongoing-${ongoingMatch!.id ?? 0}'),
        match: ongoingMatch!,
        onResume: () => onResumeMatch(ongoingMatch!),
      );
    } else if (lastPlayDay != null) {
      child = _LastPlayDayHero(
        key: ValueKey<String>(
          'hero-last-day-${lastPlayDay!.date.toIso8601String()}-${lastPlayDay!.totalPlayed}',
        ),
        summary: lastPlayDay!,
      );
    } else {
      child = const _WelcomeHero(key: ValueKey<String>('hero-welcome'));
    }

    return AnimatedSize(
      duration: AppMotion.durationOf(context, AppMotion.medium),
      curve: AppMotion.emphasized,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: AppMotion.durationOf(context, AppMotion.medium),
        switchInCurve: AppMotion.decelerate,
        switchOutCurve: AppMotion.accelerate,
        child: child,
      ),
    );
  }
}

class _HeroSurface extends StatelessWidget {
  const _HeroSurface({
    required this.child,
    this.onTap,
    this.semanticsLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final bgColor =
        isDark ? scheme.surfaceContainer : scheme.surfaceContainerLowest;
    final borderColor =
        scheme.outlineVariant.withValues(alpha: isDark ? 0.55 : 0.75);
    final radius = BorderRadius.circular(AppRadius.lg);

    if (onTap != null) {
      return AppPressable(
        onTap: onTap,
        borderRadius: radius,
        color: bgColor,
        borderColor: borderColor,
        semanticsLabel: semanticsLabel,
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: child,
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: radius,
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: child,
      ),
    );
  }
}

class _OngoingMatchHero extends StatelessWidget {
  const _OngoingMatchHero({
    super.key,
    required this.match,
    required this.onResume,
  });

  final Match match;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final teams = match.teams ?? const [];
    final visibleTeams = teams.take(3).toList(growable: false);
    final overflowCount = math.max(0, teams.length - visibleTeams.length);

    return _HeroSurface(
      onTap: onResume,
      semanticsLabel: '${l10n.home_resume_match}: ${match.game.name}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  l10n.home_in_progress_label,
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.home_resume_match,
                    style: textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Icon(
                    LucideIcons.arrowRight,
                    size: 15,
                    color: scheme.primary,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            match.game.name,
            style: textTheme.titleLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (visibleTeams.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xxs + 2),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xxs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (int i = 0; i < visibleTeams.length; i++) ...[
                  _InlineTeamScore(
                    name: visibleTeams[i].name,
                    score: visibleTeams[i].lastScore,
                  ),
                  if (i < visibleTeams.length - 1 || overflowCount > 0)
                    Text(
                      '·',
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.outline,
                      ),
                    ),
                ],
                if (overflowCount > 0)
                  Text(
                    '+$overflowCount',
                    style: textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant)
                        .tabular,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InlineTeamScore extends StatelessWidget {
  const _InlineTeamScore({
    required this.name,
    required this.score,
  });

  final String name;
  final int score;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$name ',
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          TextSpan(
            text: '$score',
            style: textTheme.bodyMedium
                ?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w700,
                )
                .tabular,
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _LastPlayDayHero extends StatelessWidget {
  const _LastPlayDayHero({
    super.key,
    required this.summary,
  });

  final LastPlayDaySummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final dateLabel = _formatRelativeDay(context, summary.date, l10n);
    final headline = _buildHeadline(summary, l10n);
    final showGameBreakdown =
        summary.games.length > 1 || summary.totalPlayed > 1;

    return _HeroSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.calendarDays,
                size: 14,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.xs - 2),
              Expanded(
                child: Text(
                  l10n.home_last_session_label(dateLabel),
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            headline,
            style: textTheme.titleLarge,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (showGameBreakdown) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final item in summary.games)
                  _DayGameChip(breakdown: item),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _formatRelativeDay(
    BuildContext context,
    DateTime date,
    AppLocalizations l10n,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) return l10n.home_date_today;
    if (diffDays == 1) return l10n.home_date_yesterday;

    final localeTag = Localizations.localeOf(context).toLanguageTag();
    if (target.year == today.year) {
      return DateFormat.MMMd(localeTag).format(target);
    }
    return DateFormat.yMMMd(localeTag).format(target);
  }

  String _buildHeadline(LastPlayDaySummary summary, AppLocalizations l10n) {
    if (summary.totalPlayed == 1) {
      if (summary.totalWon == 1) {
        return l10n.home_day_single_won(summary.lastGameName);
      }
      if (summary.totalLost == 1) {
        return l10n.home_day_single_lost(summary.lastGameName);
      }
      return l10n.home_day_single_played(summary.lastGameName);
    }

    final ownerMatches = summary.ownerMatches;
    if (ownerMatches == 0) {
      return l10n.home_day_played_only(summary.totalPlayed);
    }
    if (summary.totalLost == 0 && summary.totalWon == ownerMatches) {
      return l10n.home_day_undefeated(summary.totalWon, ownerMatches);
    }
    if (summary.totalWon == 0) {
      return l10n.home_day_winless(ownerMatches);
    }
    return l10n.home_day_mixed(summary.totalWon, ownerMatches);
  }
}

class _DayGameChip extends StatelessWidget {
  const _DayGameChip({required this.breakdown});

  final GameDayBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final String detail;
    if (breakdown.ownerMatches == 0) {
      detail = '×${breakdown.played}';
    } else if (breakdown.won > 0 && breakdown.lost > 0) {
      detail =
          '${breakdown.won}${l10n.home_win_short} · ${breakdown.lost}${l10n.home_loss_short}';
    } else if (breakdown.won > 0) {
      detail = '${breakdown.won}${l10n.home_win_short}';
    } else {
      detail = '${breakdown.lost}${l10n.home_loss_short}';
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs + 2,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: AppRadius.chip,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _iconForGameType(breakdown.gameTypeId),
            size: 13,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.xxs + 2),
          Flexible(
            child: Text(
              '${breakdown.gameName} · $detail',
              style: textTheme.labelMedium
                  ?.copyWith(color: scheme.onSurface)
                  .tabular,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeHero extends StatelessWidget {
  const _WelcomeHero({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return _HeroSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.home_welcome_title,
            style: textTheme.titleLarge,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xxs + 2),
          Text(
            l10n.home_welcome_subtitle,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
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
    final badgeIcon = _iconForGameType(game.type.id);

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
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 2,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              alignment: Alignment.center,
              child: Icon(
                badgeIcon,
                size: 20,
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
                    style: textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ruleLabel,
                    style: textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant)
                        .tabular,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (totalPlayed > 0) ...[
              const SizedBox(width: AppSpacing.sm),
              _CompactRecordBadge(won: game.won, lost: game.lost),
            ],
            const SizedBox(width: AppSpacing.xs),
            Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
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

class _CompactRecordBadge extends StatelessWidget {
  const _CompactRecordBadge({
    required this.won,
    required this.lost,
  });

  final int won;
  final int lost;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final bool hasWins = won > 0;
    final bool hasLosses = lost > 0;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs + 2,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: AppRadius.chip,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasWins) ...[
            Icon(
              LucideIcons.trophy,
              size: 12,
              color: scheme.primary,
            ),
            const SizedBox(width: 3),
            Text(
              '$won',
              style: textTheme.labelMedium
                  ?.copyWith(color: scheme.onSurface)
                  .tabular,
            ),
          ],
          if (hasWins && hasLosses) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                '·',
                style: textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
          if (hasLosses) ...[
            Icon(
              LucideIcons.x,
              size: 12,
              color: scheme.error,
            ),
            const SizedBox(width: 2),
            Text(
              '$lost',
              style: textTheme.labelMedium
                  ?.copyWith(color: scheme.onSurface)
                  .tabular,
            ),
          ],
        ],
      ),
    );
  }
}

IconData _iconForGameType(int gameTypeId) {
  switch (gameTypeId) {
    case GameType.TRUCO:
      return LucideIcons.flame;
    case GameType.GENERALA:
      return LucideIcons.dice5;
    default:
      return LucideIcons.dices;
  }
}
