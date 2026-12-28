import 'dart:async';
import 'dart:math' as math;

import 'package:anotador/controllers/game_controller.dart';
import 'package:anotador/controllers/generala_controller.dart';
import 'package:anotador/controllers/match_controller.dart';
import 'package:anotador/design_system/components/app_sheets.dart';
import 'package:anotador/design_system/components/app_skeleton.dart';
import 'package:anotador/design_system/tokens.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/generala/generala_models.dart';
import 'package:anotador/model/in_game/menu/choice.dart';
import 'package:anotador/model/match.dart';
import 'package:anotador/repositories/generala_repository.dart';
import 'package:anotador/routes/routes.dart';
import 'package:anotador/widgets/generala/generala_dice_icon.dart';
import 'package:anotador/widgets/generala/generala_end_sheet.dart';
import 'package:anotador/widgets/in_game/menu/popup_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Zero-friction, sheet-only Generala scoreboard designed for 1-second scoring
/// directly on cells without keyboards, pickers, or popups.
class GeneralaMatchScreen extends StatefulWidget {
  const GeneralaMatchScreen({
    super.key,
    required this.match,
    this.store,
    this.enableWakelock = true,
  });

  final Match match;
  final GeneralaStore? store;
  final bool enableWakelock;

  @override
  State<GeneralaMatchScreen> createState() => _GeneralaMatchScreenState();
}

class _GeneralaMatchScreenState extends State<GeneralaMatchScreen> {
  late GeneralaController _controller;
  bool _isExitDialogOpen = false;
  bool _isEndSheetOpen = false;

  @override
  void initState() {
    super.initState();
    _initController(widget.match);
    if (widget.enableWakelock) {
      unawaited(_safeSetWakelock(true));
    }
  }

  @override
  void didUpdateWidget(covariant GeneralaMatchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.match, widget.match) ||
        oldWidget.match.id != widget.match.id) {
      _controller.removeListener(_onControllerChanged);
      _controller.dispose();
      _initController(widget.match);
    }
  }

  void _initController(Match match) {
    final resolvedStore = widget.store ?? _maybeReadStore();
    _controller = GeneralaController(
      match: match,
      store: resolvedStore,
      onCommitFeedback: () {
        HapticFeedback.lightImpact();
      },
      onMatchEnded: () {
        if (!mounted) return;
        _maybeReadGameController()?.refreshStats();
      },
    );
    _controller.addListener(_onControllerChanged);
    unawaited(_controller.load());
  }

  GeneralaStore? _maybeReadStore() {
    try {
      return Provider.of<GeneralaStore>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  GameController? _maybeReadGameController() {
    try {
      return Provider.of<GameController>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  MatchController? _maybeReadMatchController() {
    try {
      return Provider.of<MatchController>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  Future<void> _safeSetWakelock(bool enabled) async {
    try {
      if (enabled) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {
      // Ignore platform channel failures in headless tests or unsupported hosts.
    }
  }

  void _onControllerChanged() {
    final event = _controller.pendingEndEvent;
    if (event != null && !_isEndSheetOpen && mounted) {
      _controller.consumeEndEvent();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_presentEndSheet(event));
        }
      });
    }
  }

  Future<void> _presentEndSheet(GeneralaEndEvent event) async {
    if (_isEndSheetOpen || !mounted) return;
    _isEndSheetOpen = true;
    try {
      HapticFeedback.mediumImpact();
      final standings = _controller.buildStandings(
        forcedWinnerIndex:
            event.type == GeneralaEndType.servida ? event.winnerIndex : null,
      );
      final action = await showGeneralaEndSheet(
        context: context,
        type: event.type,
        standings: standings,
      );
      if (!mounted) return;

      if (action == GeneralaEndAction.newMatch) {
        await _restartMatch();
      } else if (action == GeneralaEndAction.keepPlaying) {
        _controller.continueAfterServida();
      }
    } finally {
      _isEndSheetOpen = false;
    }
  }

  Future<void> _restartMatch() async {
    HapticFeedback.lightImpact();
    _controller.flushPending();
    final matchController = _maybeReadMatchController();
    if (matchController != null && widget.match.game.id != null) {
      await matchController.restartMatch();
    } else {
      await _controller.clearBoard();
    }
  }

  Future<void> _confirmExit() async {
    if (_isExitDialogOpen) return;
    _controller.flushPending();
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
        _maybeReadGameController()?.refreshStats();
        Navigator.pop(context);
      }
    } finally {
      _isExitDialogOpen = false;
    }
  }

  void _handlePopupMenu(Choice choice) {
    switch (choice.type) {
      case Choice.restartMatch:
        unawaited(_restartMatch());
        break;
      case Choice.goToSettings:
        final gameController = _maybeReadGameController();
        if (gameController != null) {
          gameController.setSelected(widget.match.game);
          Navigator.pushNamed(context, Routes.gameSettings);
        } else {
          Navigator.pushNamed(context, Routes.settings);
        }
        break;
      case Choice.exit:
        unawaited(_confirmExit());
        break;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.flushPending();
    _controller.dispose();
    if (widget.enableWakelock) {
      unawaited(_safeSetWakelock(false));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ChangeNotifierProvider<GeneralaController>.value(
      value: _controller,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          unawaited(_confirmExit());
        },
        child: Scaffold(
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
                    widget.match.game.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleLarge,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                const _GeneralaRoundChip(),
              ],
            ),
            actions: [
              const _GeneralaUndoButton(),
              InGamePopupMenu(
                callback: _handlePopupMenu,
                skip: 1, // Hide "Add team" for fixed Generala sheet.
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
          body: const GeneralaBoardView(),
        ),
      ),
    );
  }
}

class _GeneralaRoundChip extends StatelessWidget {
  const _GeneralaRoundChip();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final round = context.select<GeneralaController, int>(
      (c) => c.currentRound,
    );

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: AppRadius.chip,
      ),
      child: Text(
        l10n.generala_round(round, GeneralaCategory.values.length),
        style: textTheme.labelMedium?.tabular.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _GeneralaUndoButton extends StatelessWidget {
  const _GeneralaUndoButton();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final canUndo = context.select<GeneralaController, bool>((c) => c.canUndo);

    return IconButton(
      tooltip: l10n.generala_undo,
      onPressed: canUndo
          ? () {
              HapticFeedback.selectionClick();
              context.read<GeneralaController>().undo();
            }
          : null,
      icon: Icon(
        LucideIcons.undo2,
        size: 20,
        color: canUndo
            ? scheme.onSurface
            : scheme.onSurfaceVariant.withValues(alpha: 0.32),
      ),
    );
  }
}

/// Synchronized sticky-header + fixed-label-column Generala sheet body.
///
/// Uses granular `context.select` calls per header and per cell so tapping a
/// score only rebuilds that cell, its owner's header, and the undo toggle.
class GeneralaBoardView extends StatefulWidget {
  const GeneralaBoardView({
    super.key,
    this.denseGrid,
  });

  /// Optional explicit override for tests; when null, reads reactively from
  /// [GameController.generalaDenseGrid] (defaulting to `false` if absent).
  final bool? denseGrid;

  @override
  State<GeneralaBoardView> createState() => _GeneralaBoardViewState();
}

class _GeneralaBoardViewState extends State<GeneralaBoardView> {
  late final ScrollController _headerHController;
  late final ScrollController _bodyHController;
  bool _isSyncingScroll = false;

  GeneralaController? _subscribedController;
  int _lastActiveIndex = 0;
  double _lastColumnWidth = 0;
  double _lastViewportWidth = 0;

  @override
  void initState() {
    super.initState();
    _headerHController = ScrollController()..addListener(_syncFromHeader);
    _bodyHController = ScrollController()..addListener(_syncFromBody);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = context.read<GeneralaController>();
    if (!identical(_subscribedController, controller)) {
      _subscribedController?.removeListener(_handleActiveTurnChange);
      _subscribedController = controller;
      _lastActiveIndex = controller.activePlayerIndex;
      controller.addListener(_handleActiveTurnChange);
    }
  }

  void _syncFromHeader() {
    if (_isSyncingScroll || !_bodyHController.hasClients) return;
    _isSyncingScroll = true;
    try {
      final maxExtent = _bodyHController.position.maxScrollExtent;
      final target = _headerHController.offset.clamp(0.0, maxExtent);
      if ((_bodyHController.offset - target).abs() > 0.1) {
        _bodyHController.jumpTo(target);
      }
    } finally {
      _isSyncingScroll = false;
    }
  }

  void _syncFromBody() {
    if (_isSyncingScroll || !_headerHController.hasClients) return;
    _isSyncingScroll = true;
    try {
      final maxExtent = _headerHController.position.maxScrollExtent;
      final target = _bodyHController.offset.clamp(0.0, maxExtent);
      if ((_headerHController.offset - target).abs() > 0.1) {
        _headerHController.jumpTo(target);
      }
    } finally {
      _isSyncingScroll = false;
    }
  }

  void _handleActiveTurnChange() {
    final controller = _subscribedController;
    if (controller == null || !mounted) return;
    final nextIndex = controller.activePlayerIndex;
    if (nextIndex == _lastActiveIndex) return;
    _lastActiveIndex = nextIndex;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToPlayerColumn(nextIndex);
    });
  }

  void _scrollToPlayerColumn(int playerIndex) {
    if (!_bodyHController.hasClients ||
        _lastColumnWidth <= 0 ||
        _lastViewportWidth <= 0) {
      return;
    }
    final maxScroll = _bodyHController.position.maxScrollExtent;
    if (maxScroll <= 0.5) return;

    final colStart = playerIndex * _lastColumnWidth;
    final colEnd = colStart + _lastColumnWidth;
    final current = _bodyHController.offset;
    final visibleEnd = current + _lastViewportWidth;

    // Only auto-scroll if the active player is outside or clipped at an edge.
    const edgePadding = 12.0;
    if (colStart >= current + edgePadding &&
        colEnd <= visibleEnd - edgePadding) {
      return;
    }

    final centeredTarget =
        (colStart - (_lastViewportWidth - _lastColumnWidth) / 2)
            .clamp(0.0, maxScroll);

    final duration = AppMotion.durationOf(context, AppMotion.standard);
    if (duration == Duration.zero) {
      _bodyHController.jumpTo(centeredTarget);
    } else {
      _bodyHController.animateTo(
        centeredTarget,
        duration: duration,
        curve: AppMotion.emphasized,
      );
    }
  }

  @override
  void dispose() {
    _subscribedController?.removeListener(_handleActiveTurnChange);
    _headerHController
      ..removeListener(_syncFromHeader)
      ..dispose();
    _bodyHController
      ..removeListener(_syncFromBody)
      ..dispose();
    super.dispose();
  }

  bool _resolveDenseGrid(BuildContext context) {
    if (widget.denseGrid != null) return widget.denseGrid!;
    try {
      return context.select<GameController, bool>((c) => c.generalaDenseGrid);
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.read<GeneralaController>();
    final playerCount = controller.playerCount;
    final isLoading = context.select<GeneralaController, bool>(
      (c) => c.isLoading,
    );
    final isDense = _resolveDenseGrid(context);

    if (isLoading) {
      return _GeneralaSheetSkeleton(playerCount: math.max(2, playerCount));
    }
    if (playerCount == 0) {
      return const SizedBox.shrink();
    }

    final scheme = Theme.of(context).colorScheme;
    final textScale =
        (MediaQuery.textScalerOf(context).scale(14.0) / 14.0).clamp(1.0, 2.2);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final labelWidth = isDense
            ? (42.0 + (textScale - 1.0) * 10.0).clamp(40.0, 54.0)
            : (50.0 + (textScale - 1.0) * 14.0).clamp(48.0, 66.0);
        final viewportWidth = math.max(0.0, maxWidth - labelWidth - 1.0);
        final playerDividersWidth = math.max(0, playerCount - 1).toDouble();
        final availableForCols = math.max(0.0, viewportWidth - playerDividersWidth);

        final double columnWidth;
        if (isDense) {
          // Full-grid dense mode: fit ALL players side-by-side without scrolling.
          columnWidth = availableForCols / playerCount;
        } else {
          // Tighter scrollable mode: fits up to ~5 players on a typical phone.
          final minPlayerColWidth =
              playerCount <= 3 ? 72.0 : (71.0 + (textScale - 1.0) * 16.0);
          columnWidth = math.max(
            minPlayerColWidth,
            availableForCols / playerCount,
          );
        }

        _lastColumnWidth = columnWidth;
        _lastViewportWidth = viewportWidth;

        final headerHeight = isDense
            ? (54.0 + (textScale - 1.0) * 24.0)
            : (64.0 + (textScale - 1.0) * 28.0);
        final maxRowHeight = isDense ? 58.0 : 64.0;
        final dividerColor = scheme.outlineVariant.withValues(alpha: 0.65);
        final sectionDividerColor = scheme.outline.withValues(alpha: 0.45);
        final categories = GeneralaCategory.values;

        final headersRow = Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < playerCount; i++) ...[
              if (i > 0) Container(width: 1, color: dividerColor),
              SizedBox(
                width: columnWidth,
                child: _GeneralaPlayerHeader(
                  playerIndex: i,
                  playerName: controller.players[i].name,
                  isDense: isDense,
                ),
              ),
            ],
          ],
        );

        return Column(
          children: [
            // Sticky top header row (fixed corner + synced horizontal players)
            SizedBox(
              height: headerHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CornerHeaderCell(width: labelWidth, isDense: isDense),
                  Container(width: 1, color: dividerColor),
                  Expanded(
                    child: isDense
                        ? headersRow
                        : SingleChildScrollView(
                            controller: _headerHController,
                            scrollDirection: Axis.horizontal,
                            physics: const ClampingScrollPhysics(),
                            child: headersRow,
                          ),
                  ),
                ],
              ),
            ),
            Container(height: 1, color: dividerColor),
            // Grid body: fills viewport vertically when space allows; scrolls smoothly at 200% text.
            Expanded(
              child: LayoutBuilder(
                builder: (context, bodyConstraints) {
                  const dividersTotalHeight = 9.0 + 2.0; // 9 thin + 1 section
                  final minRowHeight = math.max(
                    kMinInteractiveDimension,
                    28.0 * textScale,
                  );
                  final availableForRows = math.max(
                    0.0,
                    bodyConstraints.maxHeight - dividersTotalHeight,
                  );
                  final fittedRowHeight = availableForRows / categories.length;
                  final rowHeight =
                      fittedRowHeight.clamp(minRowHeight, maxRowHeight);
                  final fitsAllRows =
                      rowHeight * categories.length + dividersTotalHeight <=
                          bodyConstraints.maxHeight + 0.5;

                  final gridColumn = Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var r = 0; r < categories.length; r++) ...[
                        if (r == 6)
                          Container(
                            height: 2,
                            width: isDense
                                ? viewportWidth
                                : playerCount * columnWidth + (playerCount - 1),
                            color: sectionDividerColor,
                          )
                        else if (r > 0)
                          Container(
                            height: 1,
                            width: isDense
                                ? viewportWidth
                                : playerCount * columnWidth + (playerCount - 1),
                            color: dividerColor,
                          ),
                        SizedBox(
                          height: rowHeight,
                          child: Row(
                            children: [
                              for (var p = 0; p < playerCount; p++) ...[
                                if (p > 0)
                                  Container(
                                    width: 1,
                                    color: dividerColor,
                                  ),
                                SizedBox(
                                  width: columnWidth,
                                  height: rowHeight,
                                  child: _GeneralaScoreCell(
                                    playerIndex: p,
                                    category: categories[r],
                                    isDense: isDense,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  );

                  final bodyRow = Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Fixed left category column
                      SizedBox(
                        width: labelWidth,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var r = 0; r < categories.length; r++) ...[
                              if (r == 6)
                                Container(
                                  height: 2,
                                  color: sectionDividerColor,
                                )
                              else if (r > 0)
                                Container(height: 1, color: dividerColor),
                              _CategoryLabelCell(
                                category: categories[r],
                                height: rowHeight,
                                isDense: isDense,
                              ),
                            ],
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: rowHeight * categories.length +
                            dividersTotalHeight,
                        color: dividerColor,
                      ),
                      // Horizontally synced (or full-fit dense) player columns
                      Expanded(
                        child: isDense
                            ? gridColumn
                            : RepaintBoundary(
                                child: SingleChildScrollView(
                                  controller: _bodyHController,
                                  scrollDirection: Axis.horizontal,
                                  physics: const ClampingScrollPhysics(),
                                  child: gridColumn,
                                ),
                              ),
                      ),
                    ],
                  );

                  return fitsAllRows
                      ? bodyRow
                      : SingleChildScrollView(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: bodyRow,
                        );
                },
              ),
            ),
            const _SubtleFooterHint(),
          ],
        );
      },
    );
  }
}

class _CornerHeaderCell extends StatelessWidget {
  const _CornerHeaderCell({
    required this.width,
    required this.isDense,
  });

  final double width;
  final bool isDense;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      label: l10n.generala_category_header,
      child: Tooltip(
        message: l10n.generala_category_header,
        child: Container(
          width: width,
          color: scheme.surfaceContainerLow,
          alignment: Alignment.center,
          child: Icon(
            LucideIcons.dice5,
            size: isDense ? 16 : 18,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

@immutable
class _HeaderSlice {
  const _HeaderSlice({
    required this.totalScore,
    required this.isActive,
    required this.isLeader,
    required this.isComplete,
  });

  final int totalScore;
  final bool isActive;
  final bool isLeader;
  final bool isComplete;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _HeaderSlice &&
          other.totalScore == totalScore &&
          other.isActive == isActive &&
          other.isLeader == isLeader &&
          other.isComplete == isComplete;

  @override
  int get hashCode => Object.hash(totalScore, isActive, isLeader, isComplete);
}

class _GeneralaPlayerHeader extends StatelessWidget {
  const _GeneralaPlayerHeader({
    required this.playerIndex,
    required this.playerName,
    required this.isDense,
  });

  final int playerIndex;
  final String playerName;
  final bool isDense;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration = AppMotion.durationOf(context, AppMotion.medium);

    final slice = context.select<GeneralaController, _HeaderSlice>(
      (c) => _HeaderSlice(
        totalScore: c.totalScore(playerIndex),
        isActive: c.activePlayerIndex == playerIndex && !c.isCompleted,
        isLeader: c.isLeader(playerIndex),
        isComplete: c.isPlayerComplete(playerIndex),
      ),
    );

    final bgColor = slice.isActive
        ? scheme.surfaceContainerHigh
        : scheme.surfaceContainerLow;

    final scoreColor = slice.isLeader
        ? scheme.primary
        : slice.isActive
            ? scheme.onSurface
            : scheme.onSurface.withValues(alpha: 0.72);

    final nameColor = slice.isActive
        ? scheme.onSurface
        : scheme.onSurfaceVariant.withValues(alpha: 0.85);

    return AnimatedContainer(
      duration: duration,
      curve: AppMotion.decelerate,
      color: bgColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              isDense ? 2 : AppSpacing.xxs,
              AppSpacing.xxs,
              isDense ? 2 : AppSpacing.xxs,
              AppSpacing.xxs + 2,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (slice.isLeader) ...[
                      Icon(
                        LucideIcons.crown,
                        size: isDense ? 10 : 12,
                        color: scheme.tertiary,
                      ),
                      const SizedBox(width: 2),
                    ],
                    Flexible(
                      child: Text(
                        playerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: (isDense
                                ? textTheme.labelSmall
                                : textTheme.labelMedium)
                            ?.copyWith(
                          color: nameColor,
                          fontWeight: slice.isActive
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isDense ? 1 : 2),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AnimatedSwitcher(
                      duration: AppMotion.durationOf(context, AppMotion.fast),
                      switchInCurve: AppMotion.decelerate,
                      switchOutCurve: AppMotion.accelerate,
                      transitionBuilder: (child, animation) {
                        if (disableAnimations) return child;
                        return FadeTransition(opacity: animation, child: child);
                      },
                      child: Text(
                        '${slice.totalScore}',
                        key: ValueKey<int>(slice.totalScore),
                        maxLines: 1,
                        style: (isDense
                                ? textTheme.titleMedium
                                : textTheme.titleLarge)
                            ?.tabular
                            .copyWith(
                          color: scoreColor,
                          height: 1.05,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Active turn bottom accent capsule
          Positioned(
            left: isDense ? 4 : 8,
            right: isDense ? 4 : 8,
            bottom: 0,
            child: AnimatedOpacity(
              opacity: slice.isActive ? 1.0 : 0.0,
              duration: duration,
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(3),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryLabelCell extends StatelessWidget {
  const _CategoryLabelCell({
    required this.category,
    required this.height,
    required this.isDense,
  });

  final GeneralaCategory category;
  final double height;
  final bool isDense;

  String _label(AppLocalizations l10n) {
    return switch (category) {
      GeneralaCategory.one => '1',
      GeneralaCategory.two => '2',
      GeneralaCategory.three => '3',
      GeneralaCategory.four => '4',
      GeneralaCategory.five => '5',
      GeneralaCategory.six => '6',
      GeneralaCategory.escalera => l10n.generala_escalera,
      GeneralaCategory.full => l10n.generala_full,
      GeneralaCategory.poker => l10n.generala_poker,
      GeneralaCategory.generala => l10n.generala_generala,
      GeneralaCategory.doble => l10n.generala_doble,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final fullLabel = _label(l10n);
    final monogram = fullLabel.isNotEmpty ? fullLabel[0].toUpperCase() : '';

    return Semantics(
      label: fullLabel,
      excludeSemantics: true,
      child: Tooltip(
        message: fullLabel,
        child: Container(
          height: height,
          width: double.infinity,
          color: isDark
              ? scheme.surfaceContainerLow
              : scheme.surfaceContainerLowest,
          alignment: Alignment.center,
          child: category.isNumber
              ? GeneralaDiceIcon(
                  value: category.numberValue!,
                  size: isDense ? 22 : 25,
                )
              : GeneralaMajorBadge(
                  letter: monogram,
                  size: isDense ? 22 : 25,
                ),
        ),
      ),
    );
  }
}

class _GeneralaSheetSkeleton extends StatelessWidget {
  const _GeneralaSheetSkeleton({required this.playerCount});

  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final visibleCols = math.min(playerCount, 3);
    final dividerColor = scheme.outlineVariant.withValues(alpha: 0.5);

    return Column(
      children: [
        Container(
          height: 76,
          color: scheme.surfaceContainerLow,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Row(
            children: [
              const SizedBox(
                width: 42,
                child: Center(
                  child: AppSkeletonBox(width: 24, height: 24),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              for (var i = 0; i < visibleCols; i++) ...[
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      AppSkeletonBox(width: 56, height: 12),
                      SizedBox(height: AppSpacing.xs),
                      AppSkeletonBox(width: 32, height: 20),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        Container(height: 1, color: dividerColor),
        Expanded(
          child: ListView.separated(
            physics: const NeverScrollableScrollPhysics(),
            itemCount: GeneralaCategory.values.length,
            separatorBuilder: (_, _) =>
                Container(height: 1, color: dividerColor),
            itemBuilder: (_, _) => SizedBox(
              height: 54,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 42,
                      child: Center(
                        child: AppSkeletonBox(width: 28, height: 28),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    for (var i = 0; i < visibleCols; i++)
                      const Expanded(
                        child: Center(
                          child: AppSkeletonBox(width: 26, height: 16),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

@immutable
class _CellSlice {
  const _CellSlice({
    required this.value,
    required this.isActiveColumn,
    required this.isPending,
    required this.pendingTapVersion,
  });

  final GeneralaCellValue value;
  final bool isActiveColumn;
  final bool isPending;
  final int pendingTapVersion;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _CellSlice &&
          other.value == value &&
          other.isActiveColumn == isActiveColumn &&
          other.isPending == isPending &&
          other.pendingTapVersion == pendingTapVersion;

  @override
  int get hashCode =>
      Object.hash(value, isActiveColumn, isPending, pendingTapVersion);
}

class _GeneralaScoreCell extends StatefulWidget {
  const _GeneralaScoreCell({
    required this.playerIndex,
    required this.category,
    required this.isDense,
  });

  final int playerIndex;
  final GeneralaCategory category;
  final bool isDense;

  @override
  State<_GeneralaScoreCell> createState() => _GeneralaScoreCellState();
}

class _GeneralaScoreCellState extends State<_GeneralaScoreCell> {
  bool _tapBounce = false;

  void _triggerBounce() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    setState(() => _tapBounce = true);
    Future<void>.delayed(const Duration(milliseconds: 90), () {
      if (mounted) {
        setState(() => _tapBounce = false);
      }
    });
  }

  void _handleTap() {
    HapticFeedback.selectionClick();
    _triggerBounce();
    context
        .read<GeneralaController>()
        .tapCell(widget.playerIndex, widget.category);
  }

  void _handleLongPress() {
    final crossed = context
        .read<GeneralaController>()
        .crossEmptyCell(widget.playerIndex, widget.category);
    if (crossed) {
      HapticFeedback.heavyImpact();
      _triggerBounce();
    }
  }

  String _semanticValue(AppLocalizations l10n, GeneralaCellValue val) {
    if (val.isEmpty) return l10n.generala_empty_label;
    if (val.isCrossed) return l10n.generala_crossed_label;
    if (val.isServida) return '${val.score} ${l10n.generala_servida_label}';
    return '${val.score}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final slice = context.select<GeneralaController, _CellSlice>((c) {
      final isPending = c.isPendingCell(widget.playerIndex, widget.category);
      return _CellSlice(
        value: c.cellValue(widget.playerIndex, widget.category),
        isActiveColumn:
            c.activePlayerIndex == widget.playerIndex && !c.isCompleted,
        isPending: isPending,
        pendingTapVersion: isPending ? c.pendingTapVersion : 0,
      );
    });

    final value = slice.value;
    final isActive = slice.isActiveColumn;
    final isPending = slice.isPending;

    final Color bgColor;
    if (isPending) {
      bgColor = scheme.primaryContainer.withValues(alpha: 0.42);
    } else if (value.isScored && value.isServida) {
      bgColor = isActive
          ? scheme.tertiaryContainer.withValues(alpha: 0.28)
          : scheme.tertiaryContainer.withValues(alpha: 0.16);
    } else if (isActive) {
      bgColor = scheme.surfaceContainerHigh;
    } else {
      bgColor = scheme.surface;
    }

    final Color scoreColor;
    if (isPending) {
      scoreColor = scheme.primary;
    } else if (value.isServida) {
      scoreColor = scheme.tertiary;
    } else if (isActive) {
      scoreColor = scheme.onSurface;
    } else {
      scoreColor = scheme.onSurface.withValues(alpha: 0.72);
    }

    final Widget content;
    if (value.isEmpty) {
      content = isActive
          ? Container(
              key: const ValueKey<String>('empty-active'),
              width: widget.isDense ? 12 : 16,
              height: widget.isDense ? 2.5 : 3,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.34),
                borderRadius: AppRadius.chip,
              ),
            )
          : const SizedBox.shrink(key: ValueKey<String>('empty-idle'));
    } else if (value.isCrossed) {
      content = Icon(
        LucideIcons.x,
        key: const ValueKey<String>('crossed'),
        size: widget.isDense ? 15 : 17,
        color: scheme.onSurfaceVariant.withValues(alpha: isActive ? 0.48 : 0.32),
      );
    } else {
      content = FittedBox(
        key: ValueKey<String>('score-${value.score}-${value.isServida}'),
        fit: BoxFit.scaleDown,
        child: Text(
          '${value.score}',
          maxLines: 1,
          style: (widget.isDense ? textTheme.titleSmall : textTheme.titleMedium)
              ?.tabular
              .copyWith(
            color: scoreColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    final debounceDuration = context.read<GeneralaController>().debounceDuration;
    final transitionDuration = AppMotion.durationOf(context, AppMotion.fast);

    return Semantics(
      button: true,
      label: '${widget.category.storageKey}: ${_semanticValue(l10n, value)}',
      child: Material(
        color: bgColor,
        child: InkWell(
          onTap: _handleTap,
          onLongPress: _handleLongPress,
          splashColor: scheme.primary.withValues(alpha: 0.14),
          highlightColor: scheme.primary.withValues(alpha: 0.06),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Subtle border cue while pending debounce confirmation
              if (isPending)
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: scheme.primary,
                        width: 1.8,
                      ),
                    ),
                  ),
                ),
              // Main cell value with tactile scale & smooth number switch
              Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: widget.isDense ? 2 : 4,
                  ),
                  child: AnimatedScale(
                    scale: _tapBounce ? 0.92 : 1.0,
                    duration: transitionDuration,
                    curve: AppMotion.decelerate,
                    child: AnimatedSwitcher(
                      duration: transitionDuration,
                      switchInCurve: AppMotion.decelerate,
                      switchOutCurve: AppMotion.accelerate,
                      transitionBuilder: (child, animation) {
                        if (disableAnimations) return child;
                        return FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.85, end: 1.0)
                                .animate(animation),
                            child: child,
                          ),
                        );
                      },
                      child: content,
                    ),
                  ),
                ),
              ),
              // Minimal "Servida" accent dot in top-right corner
              if (value.isScored && value.isServida)
                Positioned(
                  top: widget.isDense ? 4 : 5,
                  right: widget.isDense ? 4 : 5,
                  child: Tooltip(
                    message: l10n.generala_servida_label,
                    child: Container(
                      width: widget.isDense ? 5.5 : 6.5,
                      height: widget.isDense ? 5.5 : 6.5,
                      decoration: BoxDecoration(
                        color: scheme.tertiary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              // Draining debounce bar along bottom edge while edit is pending
              if (isPending)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _PendingCountdownBar(
                    key: ValueKey<int>(slice.pendingTapVersion),
                    duration: debounceDuration,
                    color: scheme.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PendingCountdownBar extends StatelessWidget {
  const _PendingCountdownBar({
    super.key,
    required this.duration,
    required this.color,
  });

  final Duration duration;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Container(height: 3.0, color: color);
    }

    return SizedBox(
      height: 3.0,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 1.0, end: 0.0),
        duration: duration,
        curve: Curves.linear,
        builder: (context, factor, _) {
          return Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: factor,
              heightFactor: 1.0,
              child: ColoredBox(color: color),
            ),
          );
        },
      ),
    );
  }
}

class _SubtleFooterHint extends StatelessWidget {
  const _SubtleFooterHint();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow.withValues(alpha: 0.7),
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.45),
            width: 1,
          ),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs + MediaQuery.paddingOf(context).bottom,
      ),
      child: Text(
        l10n.generala_quick_hint,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textTheme.labelSmall?.copyWith(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.78),
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }
}
