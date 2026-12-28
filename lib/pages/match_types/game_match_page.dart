import 'dart:async';
import 'dart:math' as math;

import 'package:anotador/constants/const_variables.dart';
import 'package:anotador/controllers/game_controller.dart';
import 'package:anotador/controllers/match_controller.dart';
import 'package:anotador/design_system/components/app_sheets.dart';
import 'package:anotador/design_system/tokens.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/generala_game.dart';
import 'package:anotador/model/in_game/menu/choice.dart';
import 'package:anotador/model/match.dart';
import 'package:anotador/model/match_status.dart';
import 'package:anotador/model/team.dart';
import 'package:anotador/model/team_status.dart';
import 'package:anotador/model/truco_game.dart';
import 'package:anotador/pages/match_types/generala_match_page.dart';
import 'package:anotador/pages/pick_players_page.dart';
import 'package:anotador/routes/routes.dart';
import 'package:anotador/utils/audio_helper.dart';
import 'package:anotador/widgets/in_game/menu/popup_menu.dart';
import 'package:anotador/widgets/player_board.dart';
import 'package:anotador/widgets/quick_score/quick_score_controller.dart';
import 'package:anotador/widgets/truco_board.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

/// Live match scoreboard screen for both Truco and general tabletop games.
class GameMatchScreen extends StatefulWidget {
  static const String routeName = '/match/board';

  const GameMatchScreen({super.key});

  @override
  State<GameMatchScreen> createState() => _GameMatchScreenState();
}

class _GameMatchScreenState extends State<GameMatchScreen> {
  final QuickScoreCoordinator _quickScoreCoordinator = QuickScoreCoordinator();
  final AudioHelper _trucoAudioHelper = AudioHelper();
  bool _isExitDialogOpen = false;
  bool _trucoAudioPreloaded = false;

  void _ensureTrucoAudioPreloaded() {
    if (_trucoAudioPreloaded) return;
    _trucoAudioPreloaded = true;
    unawaited(
      _trucoAudioHelper.preload(const [
        AssetsConstants.pointAdded,
        AssetsConstants.pointRemoved,
      ]),
    );
  }

  bool _resolveBoardDenseGrid(BuildContext context) {
    try {
      return context.select<GameController, bool>((c) => c.boardDenseGrid);
    } catch (_) {
      return false;
    }
  }

  void _toggleBoardDenseGrid(BuildContext context, bool current) {
    final gameController = Provider.of<GameController?>(context, listen: false);
    if (gameController == null) return;
    HapticFeedback.selectionClick();
    unawaited(gameController.setBoardDenseGrid(!current));
  }

  @override
  void dispose() {
    _quickScoreCoordinator.cancelAll();
    unawaited(_trucoAudioHelper.dispose());
    super.dispose();
  }

  Future<void> _confirmExit() async {
    if (_isExitDialogOpen) return;
    _isExitDialogOpen = true;
    try {
      final l10n = AppLocalizations.of(context)!;
      final confirmed = await showAppConfirmDialog(
        context: context,
        title: l10n.are_you_sure,
        message: l10n.match_available_later,
        confirmLabel: l10n.accept,
        cancelLabel: l10n.cancel,
      );
      if (confirmed == true && mounted) {
        _quickScoreCoordinator.cancelAll();
        Provider.of<GameController?>(context, listen: false)?.refreshStats();
        Navigator.pop(context);
      }
    } finally {
      _isExitDialogOpen = false;
    }
  }

  void _handlePopupMenu(Choice choice) {
    final controller = context.read<MatchController>();
    final match = controller.match;
    if (match == null) return;

    switch (choice.type) {
      case Choice.addTeam:
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => PickPlayersScreen(
              multipleSelection: !match.isFFA,
              unavailableUsers: match.getUsers(),
              onConfirmSelection: (users) {
                if (users.isNotEmpty) {
                  controller.addTeam(Team.createTeam(users).single);
                }
              },
            ),
          ),
        );
        break;
      case Choice.restartMatch:
        HapticFeedback.lightImpact();
        _quickScoreCoordinator.cancelAll();
        controller.restartMatch();
        break;
      case Choice.goToSettings:
        Navigator.pushNamed(context, Routes.settings);
        break;
      case Choice.exit:
        _confirmExit();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _confirmExit();
      },
      child: Selector<MatchController, _MatchSnapshot>(
        selector: (_, controller) => _MatchSnapshot.fromMatch(controller.match),
        builder: (context, snapshot, _) {
          final match = snapshot.match;
          if (match == null) {
            return Scaffold(
              appBar: AppBar(
                leading: IconButton(
                  tooltip: l10n.back,
                  icon: const Icon(LucideIcons.arrowLeft, size: 22),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              body: const SizedBox.shrink(),
            );
          }

          final isTruco = match.game is TrucoGame;
          if (isTruco) {
            _ensureTrucoAudioPreloaded();
          }
          if (match.game is GeneralaGame) {
            return GeneralaMatchScreen(
              key: ValueKey<String>(
                'generala-${match.id ?? identityHashCode(match)}',
              ),
              match: match,
            );
          }
          final teams = match.teams ?? const <Team>[];
          final wonTeam = snapshot.wonTeam;
          final showEndedBanner =
              snapshot.statusId == MatchStatus.ENDED && wonTeam != null;
          final isDenseBoard = _resolveBoardDenseGrid(context);
          final showLayoutToggle = !isTruco && teams.length > 3;

          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                tooltip: l10n.back,
                icon: const Icon(LucideIcons.arrowLeft, size: 22),
                onPressed: _confirmExit,
              ),
              titleSpacing: AppSpacing.xxs,
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      match.game.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _TargetScoreChip(targetScore: match.game.targetScore),
                ],
              ),
              actions: [
                if (showLayoutToggle)
                  IconButton(
                    tooltip: isDenseBoard
                        ? l10n.generala_view_scrollable
                        : l10n.generala_view_full_grid,
                    icon: Icon(
                      isDenseBoard
                          ? LucideIcons.columns3
                          : LucideIcons.layoutGrid,
                      size: 20,
                    ),
                    onPressed: () => _toggleBoardDenseGrid(context, isDenseBoard),
                  ),
                InGamePopupMenu(
                  callback: _handlePopupMenu,
                  skip: isTruco ? 1 : 0,
                ),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: scheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
            ),
            body: Column(
              children: [
                AnimatedSize(
                  duration: AppMotion.durationOf(context, AppMotion.standard),
                  curve: AppMotion.emphasized,
                  alignment: Alignment.topCenter,
                  child: AnimatedSwitcher(
                    duration: AppMotion.durationOf(context, AppMotion.medium),
                    switchInCurve: AppMotion.decelerate,
                    switchOutCurve: AppMotion.accelerate,
                    child: showEndedBanner
                        ? _MatchEndedBanner(
                            key: ValueKey<String>(
                              'ended-${match.id}-${wonTeam.name}',
                            ),
                            wonTeam: wonTeam,
                            targetScore: match.game.targetScore,
                            onRestart: () {
                              HapticFeedback.lightImpact();
                              _quickScoreCoordinator.cancelAll();
                              context.read<MatchController>().restartMatch();
                            },
                            onExit: () => Navigator.pop(context),
                          )
                        : const SizedBox.shrink(key: ValueKey<String>('active')),
                  ),
                ),
                Expanded(
                  child: _ScoreboardArea(
                    match: match,
                    teams: teams,
                    isTruco: isTruco,
                    denseGrid: isDenseBoard,
                    quickScoreCoordinator: _quickScoreCoordinator,
                    trucoAudioHelper: _trucoAudioHelper,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TargetScoreChip extends StatelessWidget {
  const _TargetScoreChip({required this.targetScore});

  final int targetScore;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: AppRadius.chip,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            LucideIcons.flag,
            size: 12,
            color: scheme.primary,
          ),
          const SizedBox(width: AppSpacing.xxs),
          Text(
            '$targetScore',
            style: textTheme.labelMedium?.tabular.copyWith(
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _MatchEndedBanner extends StatelessWidget {
  const _MatchEndedBanner({
    super.key,
    required this.wonTeam,
    required this.targetScore,
    required this.onRestart,
    required this.onExit,
  });

  final Team wonTeam;
  final int targetScore;
  final VoidCallback onRestart;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: AppRadius.card,
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    LucideIcons.trophy,
                    size: 20,
                    color: scheme.onPrimary,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wonTeam.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge?.copyWith(
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                      Text(
                        '${wonTeam.lastScore} / $targetScore',
                        style: textTheme.labelMedium?.tabular.copyWith(
                          color: scheme.onPrimaryContainer.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: onExit,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.onPrimaryContainer,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    side: BorderSide(
                      color: scheme.onPrimaryContainer.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    l10n.exit,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                FilledButton(
                  onPressed: onRestart,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(LucideIcons.rotateCcw, size: 16),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          l10n.restart_match,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreboardArea extends StatelessWidget {
  const _ScoreboardArea({
    required this.match,
    required this.teams,
    required this.isTruco,
    required this.denseGrid,
    required this.quickScoreCoordinator,
    required this.trucoAudioHelper,
  });

  final Match match;
  final List<Team> teams;
  final bool isTruco;
  final bool denseGrid;
  final QuickScoreCoordinator quickScoreCoordinator;
  final AudioHelper trucoAudioHelper;

  Key _teamKey(Team team, int index) {
    return ValueKey<String>(
      '${identityHashCode(match)}-${team.id ?? index}-${identityHashCode(team)}',
    );
  }

  Widget _buildBoard(Team team, int index, {bool dense = false}) {
    final key = _teamKey(team, index);
    return isTruco
        ? TrucoBoard(
            key: key,
            team: team,
            audioHelper: trucoAudioHelper,
          )
        : TeamBoard(
            key: key,
            team: team,
            quickScoreCoordinator: quickScoreCoordinator,
            dense: dense,
          );
  }

  @override
  Widget build(BuildContext context) {
    if (teams.isEmpty) {
      return const SizedBox.shrink();
    }

    final dividerColor =
        Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.7);

    if (isTruco && teams.length == 2) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _buildBoard(teams[0], 0)),
          VerticalDivider(width: 1, thickness: 1, color: dividerColor),
          Expanded(child: _buildBoard(teams[1], 1)),
        ],
      );
    }

    if (teams.length <= 3 || (denseGrid && !isTruco)) {
      final useDense = denseGrid && !isTruco && teams.length > 3;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < teams.length; i++) ...[
            if (i > 0)
              VerticalDivider(width: 1, thickness: 1, color: dividerColor),
            Expanded(child: _buildBoard(teams[i], i, dense: useDense)),
          ],
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double columnWidth = math.max(
          128.0,
          constraints.maxWidth / teams.length,
        );

        return ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: teams.length,
          separatorBuilder: (_, _) => VerticalDivider(
            width: 1,
            thickness: 1,
            color: dividerColor,
          ),
          itemBuilder: (context, index) {
            return SizedBox(
              width: columnWidth,
              child: _buildBoard(teams[index], index),
            );
          },
        );
      },
    );
  }
}

class _MatchSnapshot {
  const _MatchSnapshot({
    required this.match,
    required this.matchId,
    required this.teamsLength,
    required this.statusId,
    required this.wonTeam,
  });

  final Match? match;
  final int? matchId;
  final int teamsLength;
  final int? statusId;
  final Team? wonTeam;

  factory _MatchSnapshot.fromMatch(Match? match) {
    if (match == null) {
      return const _MatchSnapshot(
        match: null,
        matchId: null,
        teamsLength: 0,
        statusId: null,
        wonTeam: null,
      );
    }

    final teams = match.teams ?? const <Team>[];
    Team? winner;
    for (final team in teams) {
      if (team.status.id == TeamStatus.WON) {
        winner = team;
        break;
      }
    }
    if (winner == null && match.status.id == MatchStatus.ENDED) {
      final standing =
          teams.where((t) => t.status.id != TeamStatus.LOST).toList();
      if (standing.length == 1) {
        winner = standing.first;
      }
    }

    return _MatchSnapshot(
      match: match,
      matchId: match.id,
      teamsLength: teams.length,
      statusId: match.status.id,
      wonTeam: winner,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is _MatchSnapshot &&
        identical(other.match, match) &&
        other.matchId == matchId &&
        other.teamsLength == teamsLength &&
        other.statusId == statusId &&
        identical(other.wonTeam, wonTeam);
  }

  @override
  int get hashCode => Object.hash(
        identityHashCode(match),
        matchId,
        teamsLength,
        statusId,
        identityHashCode(wonTeam),
      );
}
