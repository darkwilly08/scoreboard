import 'dart:math' as math;
import 'dart:ui' show PathMetric;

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

/// Selects a deterministic phrase for the last session banner based on match
/// outcomes and [LastPlayDaySummary.sessionSeed].
String resolveLastSessionPhrase(
  LastPlayDaySummary summary,
  AppLocalizations l10n,
) {
  final total = summary.ownerMatches;
  final wins = summary.totalWon;

  if (total == 0) {
    return l10n.home_day_played_only(summary.totalPlayed);
  }

  final List<String> phrases;
  if (total == 1) {
    if (wins == 1) {
      phrases = [
        l10n.home_phrase_single_win_1,
        l10n.home_phrase_single_win_2,
      ];
    } else {
      phrases = [
        l10n.home_phrase_single_loss_1,
        l10n.home_phrase_single_loss_2,
      ];
    }
  } else if (wins == total) {
    phrases = [
      l10n.home_phrase_undefeated_1(wins, total),
      l10n.home_phrase_undefeated_2,
      l10n.home_phrase_undefeated_3,
    ];
  } else if (total % 2 == 0 && wins == total ~/ 2) {
    phrases = [
      l10n.home_phrase_even_1(wins, total),
      l10n.home_phrase_even_2,
      l10n.home_phrase_even_3,
    ];
  } else if (wins > total / 2) {
    phrases = [
      l10n.home_phrase_majority_win_1(wins, total),
      l10n.home_phrase_majority_win_2(wins, total),
      l10n.home_phrase_majority_win_3,
    ];
  } else if (wins > 0) {
    phrases = [
      l10n.home_phrase_majority_loss_1(wins, total),
      l10n.home_phrase_majority_loss_2,
      l10n.home_phrase_majority_loss_3,
    ];
  } else {
    phrases = [
      l10n.home_phrase_winless_1,
      l10n.home_phrase_winless_2(total),
      l10n.home_phrase_winless_3,
    ];
  }

  return phrases[summary.sessionSeed % phrases.length];
}

class GameListScreen extends StatefulWidget {
  const GameListScreen({
    super.key,
    this.onOpenHistory,
  });

  /// Invoked when the user taps the passive "Last session" banner to navigate
  /// to the History tab.
  final VoidCallback? onOpenHistory;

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

  void _openHistory() {
    if (widget.onOpenHistory == null) return;
    HapticFeedback.selectionClick();
    widget.onOpenHistory!();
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth >= 840
            ? (constraints.maxWidth - 760) / 2
            : AppSpacing.md;

        return Stack(
          children: [
            RefreshIndicator.adaptive(
              onRefresh: _handleRefresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      topPadding + AppSpacing.md,
                      horizontalPadding,
                      AppSpacing.sm,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: _HomeHeader(title: l10n.title),
                    ),
                  ),
                  Consumer<GameController>(
                    builder: (context, controller, _) {
                      final games = controller.games;
                      final ongoingMatch = controller.ongoingMatch;
                      final lastPlayDay = controller.lastPlayDaySummary;
                      final bottomPadding = mediaPadding.bottom +
                          (ongoingMatch != null
                              ? _OngoingMiniPlayer.estimatedHeight +
                                  _OngoingMiniPlayer.bottomGap +
                                  AppSpacing.md
                              : AppSpacing.lg);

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

                      if (games.isEmpty) {
                        return SliverMainAxisGroup(
                          slivers: [
                            if (lastPlayDay != null)
                              SliverPadding(
                                padding: EdgeInsets.fromLTRB(
                                  horizontalPadding,
                                  0,
                                  horizontalPadding,
                                  AppSpacing.md,
                                ),
                                sliver: SliverToBoxAdapter(
                                  child: _LastSessionBanner(
                                    summary: lastPlayDay,
                                    onTap: widget.onOpenHistory != null
                                        ? _openHistory
                                        : null,
                                  ),
                                ),
                              ),
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Padding(
                                padding: EdgeInsets.only(bottom: bottomPadding),
                                child: AppEmptyState(
                                  icon: LucideIcons.dices,
                                  title: l10n.empty_list(l10n.games),
                                  actionLabel: l10n.home_create_custom_game_title,
                                  actionIcon: LucideIcons.plus,
                                  onAction: _openNewGame,
                                ),
                              ),
                            ),
                          ],
                        );
                      }

                      return SliverMainAxisGroup(
                        slivers: [
                          if (lastPlayDay != null)
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(
                                horizontalPadding,
                                0,
                                horizontalPadding,
                                AppSpacing.md,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: _LastSessionBanner(
                                  summary: lastPlayDay,
                                  onTap: widget.onOpenHistory != null
                                      ? _openHistory
                                      : null,
                                ),
                              ),
                            ),
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              AppSpacing.xxs,
                              horizontalPadding,
                              AppSpacing.xs,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: _GamesSectionHeader(title: l10n.games),
                            ),
                          ),
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              0,
                              horizontalPadding,
                              AppSpacing.sm,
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
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              0,
                              horizontalPadding,
                              bottomPadding,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: _CreateCustomGameCard(
                                title: l10n.home_create_custom_game_title,
                                subtitle: l10n.home_create_custom_game_subtitle,
                                onTap: _openNewGame,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            Positioned(
              left: horizontalPadding,
              right: horizontalPadding,
              bottom: mediaPadding.bottom + _OngoingMiniPlayer.bottomGap,
              child: Selector<GameController, Match?>(
                selector: (_, controller) => controller.ongoingMatch,
                builder: (context, ongoingMatch, _) {
                  final animDuration =
                      AppMotion.durationOf(context, AppMotion.medium);
                  return AnimatedSwitcher(
                    duration: animDuration,
                    switchInCurve: AppMotion.decelerate,
                    switchOutCurve: AppMotion.accelerate,
                    transitionBuilder: (child, animation) {
                      final slide = Tween<Offset>(
                        begin: const Offset(0, 0.35),
                        end: Offset.zero,
                      ).animate(animation);
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: slide,
                          child: child,
                        ),
                      );
                    },
                    child: ongoingMatch == null
                        ? const SizedBox.shrink(
                            key: ValueKey<String>('mini-player-empty'),
                          )
                        : _OngoingMiniPlayer(
                            key: ValueKey<String>(
                              'mini-player-${ongoingMatch.id ?? 0}',
                            ),
                            match: ongoingMatch,
                            onResume: () => _resumeOngoingMatch(ongoingMatch),
                          ),
                  );
                },
              ),
            ),
          ],
        );
      },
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
  const _GamesSectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Text(
      title.toUpperCase(),
      style: textTheme.labelMedium?.copyWith(
        color: scheme.onSurfaceVariant,
        letterSpacing: 0.9,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _LastSessionBanner extends StatelessWidget {
  const _LastSessionBanner({
    required this.summary,
    this.onTap,
  });

  final LastPlayDaySummary summary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = scheme.brightness == Brightness.dark;

    final dateLabel = _formatRelativeDay(context, summary.date, l10n);
    final phrase = resolveLastSessionPhrase(summary, l10n);
    final bgColor =
        isDark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest;
    final borderColor =
        scheme.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.65);

    return AppPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      color: bgColor,
      borderColor: borderColor,
      semanticsLabel: '$dateLabel. $phrase',
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    dateLabel,
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    phrase,
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
            ),
          ],
        ),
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
}

class _OngoingMiniPlayer extends StatelessWidget {
  const _OngoingMiniPlayer({
    super.key,
    required this.match,
    required this.onResume,
  });

  static const double bottomGap = 10.0;
  static const double estimatedHeight = 64.0;

  final Match match;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = scheme.brightness == Brightness.dark;

    final scoreSummary = _formatScoreSummary(match);
    final bgColor =
        isDark ? scheme.surfaceContainerHigh : scheme.surfaceContainerLowest;
    final borderColor =
        scheme.outlineVariant.withValues(alpha: isDark ? 0.65 : 0.85);
    final shadowColor = Colors.black.withValues(alpha: isDark ? 0.36 : 0.14);

    final semantics = scoreSummary.isEmpty
        ? '${l10n.home_resume_match}: ${match.game.name}'
        : '${l10n.home_resume_match}: ${match.game.name}, $scoreSummary';

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    final liveInfo = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PulsingLiveDot(
          color: scheme.primary,
          size: 8,
        ),
        const SizedBox(width: AppSpacing.xs + 2),
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: match.game.name,
                  style: textTheme.titleSmall?.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
                if (scoreSummary.isNotEmpty) ...[
                  TextSpan(
                    text: ' · ',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  TextSpan(
                    text: scoreSummary,
                    style: textTheme.bodyMedium
                        ?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        )
                        .tabular,
                  ),
                ],
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    final resumeLink = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              l10n.home_resume_match,
              style: textTheme.labelLarge?.copyWith(
                color: scheme.primary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.xxs),
          Icon(
            LucideIcons.arrowRight,
            size: 16,
            color: scheme.primary,
          ),
        ],
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: AppPressable(
        onTap: onResume,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        color: bgColor,
        borderColor: borderColor,
        semanticsLabel: semantics,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final stackForLargeText =
                  constraints.maxWidth < 340 && textScale >= 1.5;
              if (stackForLargeText) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    liveInfo,
                    const SizedBox(height: AppSpacing.xxs),
                    Align(
                      alignment: Alignment.centerRight,
                      child: resumeLink,
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: liveInfo),
                  const SizedBox(width: AppSpacing.sm),
                  resumeLink,
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String _formatScoreSummary(Match match) {
    final teams = match.teams;
    if (teams == null || teams.isEmpty) return '';
    if (teams.length == 1) {
      return '${teams[0].name} ${teams[0].lastScore}';
    }
    if (teams.length == 2) {
      return '${teams[0].name} ${teams[0].lastScore} – ${teams[1].lastScore}';
    }
    return '${teams[0].name} ${teams[0].lastScore} · +${teams.length - 1}';
  }
}

class _PulsingLiveDot extends StatefulWidget {
  const _PulsingLiveDot({
    required this.color,
    this.size = 8,
  });

  final Color color;
  final double size;

  @override
  State<_PulsingLiveDot> createState() => _PulsingLiveDotState();
}

class _PulsingLiveDotState extends State<_PulsingLiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  bool _animating = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _opacity = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _scale = Tween<double>(begin: 0.9, end: 1.15).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations && _animating) {
      _controller.stop();
      _controller.value = 1.0;
      _animating = false;
    } else if (!disableAnimations && !_animating) {
      _controller.repeat(reverse: true);
      _animating = true;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: widget.color,
        shape: BoxShape.circle,
      ),
    );

    if (!_animating) return dot;

    return ScaleTransition(
      scale: _scale,
      child: FadeTransition(
        opacity: _opacity,
        child: dot,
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
            : scheme.surfaceContainerHigh;
    final badgeFg = isTruco
        ? scheme.onTertiaryContainer
        : isGenerala
            ? scheme.onSecondaryContainer
            : scheme.onSurfaceVariant;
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

class _CreateCustomGameCard extends StatelessWidget {
  const _CreateCustomGameCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = scheme.brightness == Brightness.dark;

    final fgColor = scheme.onSurface.withValues(alpha: 0.65);
    final subColor = scheme.onSurfaceVariant.withValues(alpha: 0.7);
    final dashColor =
        scheme.outlineVariant.withValues(alpha: isDark ? 0.75 : 1.0);

    return CustomPaint(
      painter: _DashedRRectPainter(
        color: dashColor,
        radius: AppRadius.lg,
        strokeWidth: 1.2,
        dashWidth: 6,
        dashGap: 5,
      ),
      child: AppPressable(
        onTap: onTap,
        borderRadius: AppRadius.card,
        color: Colors.transparent,
        semanticsLabel: '$title. $subtitle',
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 2,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: Center(
                  child: Icon(
                    LucideIcons.plus,
                    size: 22,
                    color: fgColor,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(color: fgColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(color: subColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
    required this.dashWidth,
    required this.dashGap,
  });

  final Color color;
  final double radius;
  final double strokeWidth;
  final double dashWidth;
  final double dashGap;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = math.min(distance + dashWidth, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashWidth + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.dashWidth != dashWidth ||
        oldDelegate.dashGap != dashGap;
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
              color: scheme.onSurfaceVariant,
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
              color: scheme.onSurfaceVariant,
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
