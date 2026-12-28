import 'dart:async';
import 'dart:math' as math;

import 'package:anotador/controllers/match_controller.dart';
import 'package:anotador/controllers/settings_controller.dart';
import 'package:anotador/design_system/components/app_sheets.dart';
import 'package:anotador/design_system/tokens.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/game.dart';
import 'package:anotador/model/team.dart';
import 'package:anotador/model/team_status.dart';
import 'package:anotador/widgets/game_title.dart';
import 'package:anotador/widgets/quick_score/quick_score_column_wrapper.dart';
import 'package:anotador/widgets/quick_score/quick_score_controller.dart';
import 'package:anotador/widgets/snackbars.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:numberpicker/numberpicker.dart';
import 'package:provider/provider.dart';

/// Round-by-round scoreboard column for normal games.
class TeamBoard extends StatefulWidget {
  const TeamBoard({
    super.key,
    required this.team,
    this.quickScoreCoordinator,
    this.dense = false,
  });

  final Team team;
  final QuickScoreCoordinator? quickScoreCoordinator;
  final bool dense;

  @override
  State<TeamBoard> createState() => _TeamBoardState();
}

class _TeamBoardState extends State<TeamBoard> {
  late final ScrollController _scrollController;
  late final QuickScoreController _quickScoreController;

  int _resolveBaseStep() {
    final step = widget.team.match?.game.npStep;
    return (step != null && step > 0) ? step : 1;
  }

  int? _resolveMinPending() {
    final game = widget.team.match?.game;
    if (game == null || game.isNegativeAllowed) return null;
    return -widget.team.lastScore;
  }

  void _syncQuickScoreConfig() {
    _quickScoreController
      ..baseStep = _resolveBaseStep()
      ..minPending = _resolveMinPending();
  }

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _quickScoreController = QuickScoreController(
      baseStep: _resolveBaseStep(),
      minPending: _resolveMinPending(),
      coordinator: widget.quickScoreCoordinator,
      onCommit: _handleQuickScoreCommit,
    );
  }

  @override
  void didUpdateWidget(covariant TeamBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncQuickScoreConfig();
  }

  @override
  void dispose() {
    _quickScoreController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleQuickScoreCommit(int delta) {
    if (delta == 0 || !mounted) return;
    final matchController = context.read<MatchController>();
    final l10n = AppLocalizations.of(context)!;
    final coordinator = widget.quickScoreCoordinator;

    Future<void> runCommit() async {
      if (widget.team.status.id != TeamStatus.PLAYING) return;
      final snapshot = matchController.captureUndoSnapshot(widget.team);
      final beforeLength = widget.team.scoreList.length;

      await matchController.addResult(widget.team, delta);
      final wasAdded = widget.team.scoreList.length == beforeLength + 1;
      if (!wasAdded || !mounted) return;

      _syncQuickScoreConfig();
      setState(() {});
      _scrollToBottom();

      showQuickScoreUndoSnackBar(
        context,
        message: '${widget.team.name}: ${formatSignedScore(delta)}',
        undoLabel: l10n.undo,
        duration: kQuickScoreUndoSnackBarDuration,
        onUndo: () {
          unawaited(
            matchController.undoCommit(snapshot).then((reverted) {
              if (!reverted || !mounted) return;
              _syncQuickScoreConfig();
              setState(() {});
            }),
          );
        },
      );
    }

    if (coordinator != null) {
      unawaited(coordinator.enqueueCommit(runCommit));
    } else {
      unawaited(runCommit());
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      final disableAnimations = MediaQuery.disableAnimationsOf(context);
      if (disableAnimations) {
        _scrollController.jumpTo(target);
      } else {
        _scrollController.animateTo(
          target,
          duration: AppMotion.medium,
          curve: AppMotion.decelerate,
        );
      }
    });
  }

  Future<void> _handleUndoLatest() async {
    widget.quickScoreCoordinator?.flushActive();
    if (widget.team.scoreList.length <= 1) return;
    final controller = context.read<MatchController>();
    HapticFeedback.selectionClick();
    await controller.removeLatestResult(widget.team);
    if (mounted) {
      _syncQuickScoreConfig();
      setState(() {});
    }
  }

  Future<void> _openScoreEntrySheet() async {
    widget.quickScoreCoordinator?.flushActive();
    final game = widget.team.match?.game;
    if (game == null) return;

    HapticFeedback.selectionClick();
    final int? delta = await showAppBottomSheet<int>(
      context: context,
      builder: (sheetContext) => _RoundScoreSheet(
        team: widget.team,
        game: game,
      ),
    );

    if (delta == null || !mounted) return;

    HapticFeedback.lightImpact();
    await context.read<MatchController>().addResult(widget.team, delta);
    if (mounted) {
      _syncQuickScoreConfig();
      setState(() {});
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final game = widget.team.match!.game;
    final scores = widget.team.scoreList;
    final roundCount = math.max(0, scores.length - 1);
    final canAddScore = widget.team.status.id == TeamStatus.PLAYING;
    final requireLongPress = context.select<SettingsController, bool>(
      (controller) => controller.requireLongPressForQuickScore,
    );
    final showRoundDeltas = context.select<SettingsController, bool>(
      (controller) => controller.showRoundDeltas,
    );
    final double progress = game.targetScore > 0
        ? (widget.team.lastScore / game.targetScore).clamp(0.0, 1.0)
        : 0.0;

    final Widget historyArea = roundCount == 0
        ? Center(
            child: Container(
              width: 24,
              height: 2,
              decoration: BoxDecoration(
                color: scheme.outlineVariant.withValues(alpha: 0.6),
                borderRadius: AppRadius.chip,
              ),
            ),
          )
        : ListView.builder(
            controller: _scrollController,
            padding: EdgeInsets.symmetric(
              horizontal: widget.dense ? 2 : AppSpacing.xs,
              vertical: AppSpacing.sm,
            ),
            itemCount: roundCount,
            itemBuilder: (context, index) {
              final scoreIndex = index + 1;
              final total = scores[scoreIndex];
              final delta = total - scores[scoreIndex - 1];
              final isFirstRound = scoreIndex == 1;
              final shouldShowDelta = showRoundDeltas && !isFirstRound;
              final isLatest = scoreIndex == scores.length - 1;

              if (isLatest) {
                return Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xxs),
                  child: _LatestRoundPill(
                    total: total,
                    delta: delta,
                    showDelta: shouldShowDelta,
                    dense: widget.dense,
                    onUndo: _handleUndoLatest,
                  ),
                );
              }

              return _PastRoundRow(
                total: total,
                delta: delta,
                showDelta: shouldShowDelta,
                dense: widget.dense,
              );
            },
          );

    return Column(
      children: [
        GameTitle(
          teamName: widget.team.name,
          score: widget.team.lastScore,
          teamStatusId: widget.team.status.id,
          progress: progress,
          isDangerProgress: !game.targetScoreWins,
          scorePulseListenable: _quickScoreController.commitPulse,
          dense: widget.dense,
        ),
        Expanded(
          child: QuickScoreColumnWrapper(
            controller: _quickScoreController,
            enabled: canAddScore,
            requireLongPress: requireLongPress,
            scrollController: _scrollController,
            child: historyArea,
          ),
        ),
        _TeamAddBar(
          enabled: canAddScore,
          teamName: widget.team.name,
          dense: widget.dense,
          onPressed: _openScoreEntrySheet,
        ),
      ],
    );
  }
}

class _PastRoundRow extends StatelessWidget {
  const _PastRoundRow({
    required this.total,
    required this.delta,
    required this.showDelta,
    this.dense = false,
  });

  final int total;
  final int delta;
  final bool showDelta;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final deltaText = delta > 0 ? '+$delta' : '$delta';
    final deltaColor = delta < 0
        ? scheme.error.withValues(alpha: 0.78)
        : scheme.onSurfaceVariant.withValues(alpha: 0.65);

    return LayoutBuilder(
      builder: (context, constraints) {
        final stackVertical = dense || constraints.maxWidth < 96;
        if (stackVertical) {
          return Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 2,
              vertical: AppSpacing.xxs,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: showDelta
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          deltaText,
                          maxLines: 1,
                          style: textTheme.labelSmall?.tabular.copyWith(
                            color: deltaColor,
                            fontWeight: FontWeight.w400,
                            height: 1.05,
                          ),
                        ),
                        Text(
                          '$total',
                          maxLines: 1,
                          style: textTheme.labelMedium?.tabular.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                          ),
                        ),
                      ],
                    )
                  : Text(
                      '$total',
                      maxLines: 1,
                      style: textTheme.labelMedium?.tabular.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        height: 1.15,
                      ),
                    ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxs,
            vertical: AppSpacing.xxs + 1,
          ),
          child: showDelta
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        deltaText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.tabular.copyWith(
                          color: delta < 0
                              ? scheme.error.withValues(alpha: 0.8)
                              : scheme.onSurfaceVariant.withValues(alpha: 0.7),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xxs + 2),
                    Flexible(
                      child: Text(
                        '$total',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.tabular.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                )
              : Center(
                  child: Text(
                    '$total',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.tabular.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class _LatestRoundPill extends StatelessWidget {
  const _LatestRoundPill({
    required this.total,
    required this.delta,
    required this.showDelta,
    required this.onUndo,
    this.dense = false,
  });

  final int total;
  final int delta;
  final bool showDelta;
  final VoidCallback onUndo;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;

    final String deltaText = delta > 0 ? '+$delta' : '$delta';
    final Color deltaColor = delta > 0
        ? scheme.primary
        : delta < 0
            ? scheme.error
            : scheme.onSurfaceVariant;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = dense || constraints.maxWidth < 132;
        final isUltraNarrow = constraints.maxWidth < 72;

        final Widget scoreSummary = FittedBox(
          fit: BoxFit.scaleDown,
          alignment: isCompact ? Alignment.center : Alignment.centerLeft,
          child: showDelta
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: isCompact
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    Text(
                      deltaText,
                      maxLines: 1,
                      style: textTheme.labelSmall?.tabular.copyWith(
                        color: deltaColor,
                      ),
                    ),
                    Text(
                      '$total',
                      maxLines: 1,
                      style: (isUltraNarrow
                              ? textTheme.labelLarge
                              : textTheme.titleMedium)
                          ?.tabular
                          .copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                )
              : Text(
                  '$total',
                  maxLines: 1,
                  style: (isUltraNarrow
                          ? textTheme.labelLarge
                          : textTheme.titleMedium)
                      ?.tabular
                      .copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                ),
        );

        final Widget undoButton = IconButton(
          onPressed: onUndo,
          tooltip: l10n.cancel,
          icon: Icon(
            LucideIcons.undo2,
            size: isUltraNarrow ? 15 : 18,
            color: scheme.onSurfaceVariant,
          ),
          constraints: BoxConstraints(
            minWidth: isUltraNarrow ? 30 : 48,
            minHeight: isUltraNarrow ? 34 : 48,
          ),
          padding: EdgeInsets.zero,
          visualDensity: isUltraNarrow
              ? VisualDensity.compact
              : VisualDensity.standard,
        );

        return Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: AppRadius.input,
          ),
          padding: isUltraNarrow
              ? const EdgeInsets.fromLTRB(2, AppSpacing.xxs, 2, 2)
              : isCompact
                  ? const EdgeInsets.fromLTRB(
                      AppSpacing.xs,
                      AppSpacing.xs,
                      AppSpacing.xs,
                      AppSpacing.xxs,
                    )
                  : const EdgeInsets.fromLTRB(
                      AppSpacing.sm,
                      AppSpacing.xs,
                      AppSpacing.xxs,
                      AppSpacing.xs,
                    ),
          child: isCompact
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    scoreSummary,
                    undoButton,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: scoreSummary),
                    undoButton,
                  ],
                ),
        );
      },
    );
  }
}

class _TeamAddBar extends StatelessWidget {
  const _TeamAddBar({
    required this.enabled,
    required this.teamName,
    required this.onPressed,
    this.dense = false,
  });

  final bool enabled;
  final String teamName;
  final VoidCallback onPressed;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: dense
            ? const EdgeInsets.fromLTRB(2, AppSpacing.xxs + 2, 2, AppSpacing.sm)
            : const EdgeInsets.fromLTRB(
                AppSpacing.xs,
                AppSpacing.xs,
                AppSpacing.xs,
                AppSpacing.sm,
              ),
        child: Semantics(
          button: enabled,
          label: '$teamName +',
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.tonal(
                onPressed: enabled ? onPressed : null,
                style: FilledButton.styleFrom(
                  minimumSize: Size(dense ? 28 : 48, 48),
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.input,
                  ),
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  disabledBackgroundColor:
                      scheme.surfaceContainerLow.withValues(alpha: 0.7),
                  disabledForegroundColor:
                      scheme.onSurfaceVariant.withValues(alpha: 0.38),
                ),
                child: Icon(LucideIcons.plus, size: dense ? 18 : 22),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundScoreSheet extends StatefulWidget {
  const _RoundScoreSheet({
    required this.team,
    required this.game,
  });

  final Team team;
  final Game game;

  @override
  State<_RoundScoreSheet> createState() => _RoundScoreSheetState();
}

class _RoundScoreSheetState extends State<_RoundScoreSheet> {
  late final TextEditingController _textController;
  late final bool _hasNumberPicker;
  late final int _npMin;
  late final int _npMax;
  late final int _npStep;
  late int _pickerValue;
  bool _isAdd = true;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController();

    final minVal = widget.game.npMinVal;
    final maxVal = widget.game.npMaxVal;

    if (minVal != null && maxVal != null && maxVal >= minVal) {
      _hasNumberPicker = true;
      _npMin = minVal;
      _npMax = maxVal;
      _npStep = (widget.game.npStep != null && widget.game.npStep! > 0)
          ? widget.game.npStep!
          : 1;
      if (_npMin <= 0 && _npMax >= 0) {
        final stepsToZero = ((0 - _npMin) / _npStep).round();
        _pickerValue = (_npMin + stepsToZero * _npStep).clamp(_npMin, _npMax);
      } else {
        _pickerValue = _npMin;
      }
    } else {
      _hasNumberPicker = false;
      _npMin = 0;
      _npMax = 0;
      _npStep = 1;
      _pickerValue = 0;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _textController.text.trim();
    final typed = int.tryParse(trimmed);

    final int value;
    if (typed != null) {
      value = _isAdd ? typed : -typed;
    } else if (_hasNumberPicker) {
      value = _isAdd ? _pickerValue : -_pickerValue.abs();
    } else {
      return;
    }

    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final hasTypedValue = int.tryParse(_textController.text.trim()) != null;
    final canSubmit = _hasNumberPicker || hasTypedValue;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xxs,
        AppSpacing.lg,
        bottomInset + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.team.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.headlineSmall,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xxs + 2,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: AppRadius.chip,
                ),
                child: Text(
                  '${widget.team.lastScore} / ${widget.game.targetScore}',
                  style: textTheme.labelMedium?.tabular.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            style: ButtonStyle(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return _isAdd
                      ? scheme.primaryContainer
                      : scheme.errorContainer;
                }
                return null;
              }),
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return _isAdd
                      ? scheme.onPrimaryContainer
                      : scheme.onErrorContainer;
                }
                return scheme.onSurfaceVariant;
              }),
            ),
            segments: const [
              ButtonSegment<bool>(
                value: true,
                icon: Icon(LucideIcons.plus, size: 20),
                tooltip: '+',
              ),
              ButtonSegment<bool>(
                value: false,
                icon: Icon(LucideIcons.minus, size: 20),
                tooltip: '-',
              ),
            ],
            selected: {_isAdd},
            onSelectionChanged: (selection) {
              HapticFeedback.selectionClick();
              setState(() => _isAdd = selection.first);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _textController,
            autofocus: !_hasNumberPicker,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            style: textTheme.titleLarge?.tabular,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (canSubmit) _submit();
            },
            decoration: InputDecoration(
              hintText: l10n.table_header_score,
              prefixIcon: Icon(
                _isAdd ? LucideIcons.plus : LucideIcons.minus,
                size: 18,
                color: _isAdd ? scheme.primary : scheme.error,
              ),
            ),
          ),
          if (_hasNumberPicker) ...[
            const SizedBox(height: AppSpacing.md),
            Center(
              child: NumberPicker(
                minValue: _npMin,
                maxValue: _npMax,
                step: _npStep,
                value: _pickerValue,
                axis: Axis.horizontal,
                itemCount: 3,
                itemHeight: 56,
                itemWidth: 84,
                haptics: true,
                textMapper: (numberText) {
                  if (!_isAdd &&
                      numberText != '0' &&
                      !numberText.startsWith('-')) {
                    return '-$numberText';
                  }
                  return numberText;
                },
                selectedTextStyle: textTheme.headlineMedium?.tabular.copyWith(
                  color: _isAdd ? scheme.primary : scheme.error,
                ),
                textStyle: textTheme.titleMedium?.tabular.copyWith(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.55),
                ),
                decoration: BoxDecoration(
                  color: (_isAdd
                          ? scheme.primaryContainer
                          : scheme.errorContainer)
                      .withValues(alpha: 0.35),
                  borderRadius: AppRadius.input,
                ),
                onChanged: (value) {
                  setState(() {
                    _pickerValue = value;
                    if (_textController.text.isNotEmpty) {
                      _textController.clear();
                    }
                  });
                },
              ),
            ),
          ],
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
                  onPressed: canSubmit ? _submit : null,
                  child: Text(l10n.accept),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
