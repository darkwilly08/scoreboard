import 'package:anotador/design_system/tokens.dart';
import 'package:anotador/widgets/quick_score/quick_score_controller.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Wraps a player column to provide quick point entry via:
/// - Long press (~300ms) + vertical scrubbing (up adds, down subtracts).
/// - Optional direct tap start when [requireLongPress] is `false`.
/// - Immediate vertical drag (0ms hold) whenever the column is active, and also
///   on inactive columns when [requireLongPress] is `false` and the inner list
///   does not overflow vertically.
/// - Upper/lower half fine-tuning taps while the auto-commit timer is active.
///
/// Uses [ValueListenableBuilder] and local [AnimationController]s so scrubbing
/// never rebuilds the parent screen or sibling columns.
class QuickScoreColumnWrapper extends StatefulWidget {
  const QuickScoreColumnWrapper({
    super.key,
    required this.controller,
    required this.enabled,
    required this.requireLongPress,
    required this.child,
    this.scrollController,
  });

  final QuickScoreController controller;
  final bool enabled;
  final bool requireLongPress;
  final ScrollController? scrollController;
  final Widget child;

  @override
  State<QuickScoreColumnWrapper> createState() =>
      _QuickScoreColumnWrapperState();
}

class _QuickScoreColumnWrapperState extends State<QuickScoreColumnWrapper>
    with TickerProviderStateMixin {
  late final AnimationController _countdownController;
  late final AnimationController _commitFlyController;
  int _lastTimerGeneration = 0;
  int _lastCommitSequence = 0;
  int _flyingDelta = 0;
  double _verticalDragOriginDy = 0.0;
  bool _isActive = false;
  bool _listCanScroll = false;

  @override
  void initState() {
    super.initState();
    _countdownController = AnimationController(
      vsync: this,
      duration: widget.controller.autoCommitDuration,
      value: 1.0,
    );
    _commitFlyController = AnimationController(
      vsync: this,
      duration: AppMotion.standard,
    );
    _isActive = widget.controller.state.value.isActive;
    _lastTimerGeneration = widget.controller.state.value.timerGeneration;
    _lastCommitSequence = widget.controller.state.value.commitSequence;
    widget.controller.state.addListener(_onStateChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncScrollability());
  }

  @override
  void didUpdateWidget(covariant QuickScoreColumnWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.state.removeListener(_onStateChanged);
      _isActive = widget.controller.state.value.isActive;
      _lastTimerGeneration = widget.controller.state.value.timerGeneration;
      _lastCommitSequence = widget.controller.state.value.commitSequence;
      _countdownController.duration = widget.controller.autoCommitDuration;
      widget.controller.state.addListener(_onStateChanged);
    }
    if (!widget.enabled && oldWidget.enabled) {
      widget.controller.cancel();
    }
    if (!identical(oldWidget.scrollController, widget.scrollController)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncScrollability());
    }
  }

  @override
  void dispose() {
    widget.controller.state.removeListener(_onStateChanged);
    _countdownController.dispose();
    _commitFlyController.dispose();
    super.dispose();
  }

  void _syncScrollability() {
    if (!mounted) return;
    final sc = widget.scrollController;
    final canScroll = sc != null && sc.hasClients && sc.position.maxScrollExtent > 0;
    if (canScroll != _listCanScroll) {
      setState(() => _listCanScroll = canScroll);
    }
  }

  bool _handleScrollMetrics(ScrollMetricsNotification notification) {
    final canScroll = notification.metrics.maxScrollExtent > 0;
    if (canScroll != _listCanScroll && mounted) {
      setState(() => _listCanScroll = canScroll);
    }
    return false;
  }

  void _onStateChanged() {
    if (!mounted) return;
    final state = widget.controller.state.value;

    if (state.isActive != _isActive) {
      setState(() => _isActive = state.isActive);
    }

    if (state.isTimerRunning) {
      if (state.timerGeneration != _lastTimerGeneration) {
        _lastTimerGeneration = state.timerGeneration;
        _countdownController.duration = widget.controller.autoCommitDuration;
        _countdownController.reverse(from: 1.0);
      }
    } else {
      _lastTimerGeneration = state.timerGeneration;
      _countdownController.stop();
      _countdownController.value = 1.0;
    }

    if (state.commitSequence != _lastCommitSequence) {
      _lastCommitSequence = state.commitSequence;
      _flyingDelta = state.lastCommittedDelta;
      if (MediaQuery.disableAnimationsOf(context)) {
        _commitFlyController.value = 0.0;
      } else {
        _commitFlyController.forward(from: 0.0);
      }
    }
  }

  void _handleLongPressStart(LongPressStartDetails details) {
    if (!widget.enabled) return;
    widget.controller.beginScrubbing(
      isContinuation: widget.controller.isActive,
    );
  }

  void _handleLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    if (!widget.enabled) return;
    widget.controller.updateScrub(details.offsetFromOrigin.dy);
  }

  void _handleLongPressEnd(LongPressEndDetails details) {
    if (!widget.enabled) return;
    widget.controller.endScrub();
  }

  void _handleLongPressCancel() {
    if (!widget.enabled) return;
    widget.controller.endScrub();
  }

  void _handleVerticalDragStart(DragStartDetails details) {
    if (!widget.enabled) return;
    _verticalDragOriginDy = details.localPosition.dy;
    widget.controller.beginScrubbing(
      isContinuation: widget.controller.isActive,
    );
  }

  void _handleVerticalDragUpdate(DragUpdateDetails details) {
    if (!widget.enabled) return;
    widget.controller.updateScrub(details.localPosition.dy - _verticalDragOriginDy);
  }

  void _handleVerticalDragEnd(DragEndDetails details) {
    if (!widget.enabled) return;
    widget.controller.endScrub();
  }

  void _handleVerticalDragCancel() {
    if (!widget.enabled) return;
    widget.controller.endScrub();
  }

  void _handleTapUp(TapUpDetails details, double height) {
    if (!widget.enabled) return;
    if (widget.controller.isActive) {
      final bool isUpperHalf = details.localPosition.dy < (height / 2);
      widget.controller.tapAdjust(isUpperHalf: isUpperHalf);
    } else if (!widget.requireLongPress) {
      widget.controller.tapDirectStart();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool enableTap = widget.enabled && (_isActive || !widget.requireLongPress);
    final bool enableImmediateVerticalDrag =
        widget.enabled && (_isActive || (!widget.requireLongPress && !_listCanScroll));

    return NotificationListener<ScrollMetricsNotification>(
      onNotification: _handleScrollMetrics,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double columnHeight = constraints.maxHeight;

          return RawGestureDetector(
            behavior: _isActive
                ? HitTestBehavior.opaque
                : HitTestBehavior.translucent,
            gestures: <Type, GestureRecognizerFactory>{
              LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<
                  LongPressGestureRecognizer>(
                () => LongPressGestureRecognizer(
                  duration: kQuickScoreLongPressDuration,
                  debugOwner: this,
                ),
                (LongPressGestureRecognizer instance) {
                  instance
                    ..onLongPressStart =
                        widget.enabled ? _handleLongPressStart : null
                    ..onLongPressMoveUpdate =
                        widget.enabled ? _handleLongPressMoveUpdate : null
                    ..onLongPressEnd =
                        widget.enabled ? _handleLongPressEnd : null
                    ..onLongPressCancel =
                        widget.enabled ? _handleLongPressCancel : null;
                },
              ),
              if (enableTap)
                TapGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                  () => TapGestureRecognizer(debugOwner: this),
                  (TapGestureRecognizer instance) {
                    instance.onTapUp =
                        (details) => _handleTapUp(details, columnHeight);
                  },
                ),
              if (enableImmediateVerticalDrag)
                VerticalDragGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<
                        VerticalDragGestureRecognizer>(
                  () => VerticalDragGestureRecognizer(debugOwner: this),
                  (VerticalDragGestureRecognizer instance) {
                    instance
                      ..onStart = _handleVerticalDragStart
                      ..onUpdate = _handleVerticalDragUpdate
                      ..onEnd = _handleVerticalDragEnd
                      ..onCancel = _handleVerticalDragCancel;
                  },
                ),
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                AbsorbPointer(
                  absorbing: _isActive,
                  child: widget.child,
                ),
                ValueListenableBuilder<QuickScoreState>(
                  valueListenable: widget.controller.state,
                  builder: (context, state, _) {
                    if (!state.isActive) {
                      return const SizedBox.shrink();
                    }

                    final scheme = Theme.of(context).colorScheme;
                    final isNegative = state.pendingPoints < 0;
                    final containerColor = isNegative
                        ? scheme.errorContainer
                        : scheme.primaryContainer;
                    final onContainerColor = isNegative
                        ? scheme.onErrorContainer
                        : scheme.onPrimaryContainer;
                    final accentColor =
                        isNegative ? scheme.error : scheme.primary;
                    final showTapHints =
                        !state.isScrubbing && state.isTimerRunning;

                    return IgnorePointer(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AnimatedContainer(
                            duration:
                                AppMotion.durationOf(context, AppMotion.fast),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHigh.withValues(
                                alpha: state.isScrubbing ? 0.36 : 0.20,
                              ),
                              border: Border.all(
                                color: state.isScrubbing
                                    ? accentColor.withValues(alpha: 0.32)
                                    : scheme.outlineVariant
                                        .withValues(alpha: 0.72),
                                width: state.isScrubbing ? 1.5 : 1.0,
                              ),
                            ),
                          ),
                          if (showTapHints)
                            _FineTuneTapHints(
                              baseStep: widget.controller.baseStep,
                            ),
                          Center(
                            child: _PendingScoreBadge(
                              pendingPoints: state.pendingPoints,
                              activeTierStep: state.activeTierStep,
                              baseStep: widget.controller.baseStep,
                              isScrubbing: state.isScrubbing,
                              isTimerRunning: state.isTimerRunning,
                              containerColor: containerColor,
                              onContainerColor: onContainerColor,
                              accentColor: accentColor,
                              countdownAnimation: _countdownController,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _commitFlyController,
                    builder: (context, _) {
                      if (!_commitFlyController.isAnimating ||
                          _flyingDelta == 0) {
                        return const SizedBox.shrink();
                      }
                      final t = CurvedAnimation(
                        parent: _commitFlyController,
                        curve: AppMotion.decelerate,
                      ).value;
                      final scheme = Theme.of(context).colorScheme;
                      final textTheme = Theme.of(context).textTheme;
                      final isNegative = _flyingDelta < 0;
                      final containerColor = isNegative
                          ? scheme.errorContainer
                          : scheme.primaryContainer;
                      final onContainerColor = isNegative
                          ? scheme.onErrorContainer
                          : scheme.onPrimaryContainer;
                      final opacity = (1.0 - t).clamp(0.0, 1.0);
                      final offsetY = -(columnHeight * 0.34) * t;
                      final scale = 1.0 - (0.20 * t);

                      return Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Transform.translate(
                          offset: Offset(0, offsetY),
                          child: Transform.scale(
                            scale: scale,
                            child: Opacity(
                              opacity: opacity,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: containerColor,
                                  borderRadius: AppRadius.chip,
                                ),
                                child: Text(
                                  formatSignedScore(_flyingDelta),
                                  style: textTheme.titleLarge?.tabular.copyWith(
                                    color: onContainerColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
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
          );
        },
      ),
    );
  }
}

class _FineTuneTapHints extends StatelessWidget {
  const _FineTuneTapHints({required this.baseStep});

  final int baseStep;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        children: [
          const Spacer(flex: 3),
          _TapZonePill(
            icon: LucideIcons.plus,
            label: '$baseStep',
            iconColor: scheme.primary.withValues(alpha: 0.78),
            labelColor: scheme.onSurfaceVariant,
            backgroundColor:
                scheme.surfaceContainerHighest.withValues(alpha: 0.92),
            borderColor: scheme.outlineVariant.withValues(alpha: 0.55),
            textTheme: textTheme,
          ),
          const Spacer(flex: 2),
          Divider(
            height: 1,
            thickness: 1,
            indent: AppSpacing.md,
            endIndent: AppSpacing.md,
            color: scheme.outlineVariant.withValues(alpha: 0.30),
          ),
          const Spacer(flex: 2),
          _TapZonePill(
            icon: LucideIcons.minus,
            label: '$baseStep',
            iconColor: scheme.error.withValues(alpha: 0.78),
            labelColor: scheme.onSurfaceVariant,
            backgroundColor:
                scheme.surfaceContainerHighest.withValues(alpha: 0.92),
            borderColor: scheme.outlineVariant.withValues(alpha: 0.55),
            textTheme: textTheme,
          ),
          const Spacer(flex: 3),
        ],
      ),
    );
  }
}

class _TapZonePill extends StatelessWidget {
  const _TapZonePill({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.labelColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.textTheme,
  });

  final IconData icon;
  final String label;
  final Color iconColor;
  final Color labelColor;
  final Color backgroundColor;
  final Color borderColor;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xxs + 1,
          ),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: AppRadius.chip,
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: 2),
              Text(
                label,
                style: textTheme.labelMedium?.tabular.copyWith(
                  color: labelColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PendingScoreBadge extends StatelessWidget {
  const _PendingScoreBadge({
    required this.pendingPoints,
    required this.activeTierStep,
    required this.baseStep,
    required this.isScrubbing,
    required this.isTimerRunning,
    required this.containerColor,
    required this.onContainerColor,
    required this.accentColor,
    required this.countdownAnimation,
  });

  final int pendingPoints;
  final int activeTierStep;
  final int baseStep;
  final bool isScrubbing;
  final bool isTimerRunning;
  final Color containerColor;
  final Color onContainerColor;
  final Color accentColor;
  final Animation<double> countdownAnimation;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final showTierChip = isScrubbing && activeTierStep > baseStep;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          if (isScrubbing)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
              child: Icon(
                LucideIcons.chevronUp,
                size: 16,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.62),
              ),
            ),
          Container(
            decoration: BoxDecoration(
              color: containerColor,
              borderRadius: AppRadius.card,
              border: Border.all(
                color: accentColor.withValues(alpha: isScrubbing ? 0.34 : 0.22),
                width: 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 92),
              child: IntrinsicWidth(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.sm + 2,
                        AppSpacing.xs + 2,
                        AppSpacing.sm + 2,
                        AppSpacing.xs + 2,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formatSignedScore(pendingPoints),
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          style: textTheme.headlineMedium?.tabular.copyWith(
                            color: onContainerColor,
                            fontWeight: FontWeight.w700,
                            height: 1.05,
                          ),
                        ),
                      ),
                    ),
                    if (showTierChip)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.xxs + 2,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: onContainerColor.withValues(alpha: 0.12),
                              borderRadius: AppRadius.chip,
                            ),
                            child: Text(
                              '±$activeTierStep',
                              style: textTheme.labelSmall?.tabular.copyWith(
                                color: onContainerColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (isTimerRunning)
                      AnimatedBuilder(
                        animation: countdownAnimation,
                        builder: (context, _) {
                          return SizedBox(
                            height: 3,
                            child: LinearProgressIndicator(
                              value: countdownAnimation.value.clamp(0.0, 1.0),
                              minHeight: 3,
                              backgroundColor:
                                  onContainerColor.withValues(alpha: 0.12),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                accentColor.withValues(alpha: 0.65),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (isScrubbing)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Icon(
                LucideIcons.chevronDown,
                size: 16,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.62),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
