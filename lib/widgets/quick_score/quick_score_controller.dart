import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Auto-commit wait time after the last scrub release or fine-tune tap.
const Duration kQuickScoreAutoCommitDuration = Duration(milliseconds: 1800);

/// Quiet delay after the last tap/adjustment before starting the auto-commit
/// countdown bar, preventing visual jitter during rapid +/- taps.
const Duration kQuickScoreTimerStartDebounce = Duration(milliseconds: 250);

/// Duration for the floating Undo SnackBar after an auto-commit.
const Duration kQuickScoreUndoSnackBarDuration = Duration(seconds: 3);

/// Long-press threshold used to enter scrubbing mode without blocking list scroll.
const Duration kQuickScoreLongPressDuration = Duration(milliseconds: 300);

/// Vertical movement dead zone around the press origin to ignore thumb jitter.
const double kQuickScoreDeadZone = 10.0;

/// Vertical pixels needed to advance one step tick while scrubbing.
const double kQuickScorePixelsPerStep = 22.0;

/// Distance from origin where tier 2 acceleration activates.
const double kQuickScoreTier2Distance = 72.0;

/// Distance from origin where tier 3 acceleration activates.
const double kQuickScoreTier3Distance = 156.0;

/// Pure step calculation scaled to [baseStep] based on vertical drag offset [dy].
///
/// Examples:
/// - `baseStep = 1`: `1` -> `5` -> `10`
/// - `baseStep = 50`: `50` -> `100` -> `500`
int calculateStepForOffset(double dy, int baseStep) {
  final int safeBase = baseStep > 0 ? baseStep : 1;
  final double distance = dy.abs();

  if (distance >= kQuickScoreTier3Distance) {
    return safeBase * 10;
  }
  if (distance >= kQuickScoreTier2Distance) {
    return safeBase < 10 ? safeBase * 5 : safeBase * 2;
  }
  return safeBase;
}

/// Formats a signed score delta for badges and snackbars (e.g. `+150`, `-20`, `+0`).
String formatSignedScore(int value) {
  if (value > 0) return '+$value';
  if (value < 0) return '$value';
  return '+0';
}

/// Immutable UI state emitted by [QuickScoreController] via a [ValueNotifier].
@immutable
class QuickScoreState {
  const QuickScoreState({
    this.isActive = false,
    this.isScrubbing = false,
    this.pendingPoints = 0,
    this.isTimerRunning = false,
    this.activeTierStep = 1,
    this.timerGeneration = 0,
    this.commitSequence = 0,
    this.lastCommittedDelta = 0,
  });

  /// Whether this column is currently in quick-score pending mode.
  final bool isActive;

  /// Whether the user is actively holding & dragging vertically.
  final bool isScrubbing;

  /// Current uncommitted point delta (`+` or `-`).
  final int pendingPoints;

  /// Whether the auto-commit countdown timer is currently running.
  final bool isTimerRunning;

  /// Current acceleration tier step size while scrubbing.
  final int activeTierStep;

  /// Incremented every time the countdown timer starts or restarts so the
  /// local progress animation restarts cleanly without rebuilding parents.
  final int timerGeneration;

  /// Incremented every time a non-zero commit completes to drive micro-pulses.
  final int commitSequence;

  /// Delta of the most recent non-zero commit.
  final int lastCommittedDelta;

  QuickScoreState copyWith({
    bool? isActive,
    bool? isScrubbing,
    int? pendingPoints,
    bool? isTimerRunning,
    int? activeTierStep,
    int? timerGeneration,
    int? commitSequence,
    int? lastCommittedDelta,
  }) {
    return QuickScoreState(
      isActive: isActive ?? this.isActive,
      isScrubbing: isScrubbing ?? this.isScrubbing,
      pendingPoints: pendingPoints ?? this.pendingPoints,
      isTimerRunning: isTimerRunning ?? this.isTimerRunning,
      activeTierStep: activeTierStep ?? this.activeTierStep,
      timerGeneration: timerGeneration ?? this.timerGeneration,
      commitSequence: commitSequence ?? this.commitSequence,
      lastCommittedDelta: lastCommittedDelta ?? this.lastCommittedDelta,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is QuickScoreState &&
        other.isActive == isActive &&
        other.isScrubbing == isScrubbing &&
        other.pendingPoints == pendingPoints &&
        other.isTimerRunning == isTimerRunning &&
        other.activeTierStep == activeTierStep &&
        other.timerGeneration == timerGeneration &&
        other.commitSequence == commitSequence &&
        other.lastCommittedDelta == lastCommittedDelta;
  }

  @override
  int get hashCode => Object.hash(
        isActive,
        isScrubbing,
        pendingPoints,
        isTimerRunning,
        activeTierStep,
        timerGeneration,
        commitSequence,
        lastCommittedDelta,
      );
}

/// Coordinates multiple [QuickScoreController] instances across scoreboard columns
/// so switching to column B immediately commits column A and serializes commits.
class QuickScoreCoordinator {
  QuickScoreController? _active;
  final Set<QuickScoreController> _controllers = <QuickScoreController>{};
  Future<void> _commitQueue = Future<void>.value();

  QuickScoreController? get activeController => _active;

  void register(QuickScoreController controller) {
    _controllers.add(controller);
  }

  void unregister(QuickScoreController controller) {
    _controllers.remove(controller);
    if (identical(_active, controller)) {
      _active = null;
    }
  }

  /// Ensures [controller] becomes the sole active column. If another column
  /// currently has pending points, it is committed immediately.
  void activate(QuickScoreController controller) {
    final previous = _active;
    if (previous != null && !identical(previous, controller)) {
      _active = null;
      previous.commitNow();
    }
    _active = controller;
  }

  /// Clears active tracking if [controller] is currently the active column.
  void clearIfActive(QuickScoreController controller) {
    if (identical(_active, controller)) {
      _active = null;
    }
  }

  /// Commits whichever column is currently active (e.g. before opening the `+` sheet).
  void flushActive() {
    final active = _active;
    if (active != null) {
      _active = null;
      active.commitNow();
    }
  }

  /// Cancels all active timers across registered columns without committing.
  void cancelAll() {
    _active = null;
    for (final controller in _controllers.toList(growable: false)) {
      controller.cancel();
    }
  }

  /// Serializes asynchronous commit writes so switching columns rapidly never
  /// interleaves match status or score database updates.
  Future<void> enqueueCommit(Future<void> Function() task) {
    final next = _commitQueue.then((_) => task()).catchError((_) {});
    _commitQueue = next;
    return next;
  }
}

/// Per-column controller encapsulating gesture math, acceleration tiers,
/// haptic callbacks, and the auto-commit countdown timer.
class QuickScoreController {
  QuickScoreController({
    required int baseStep,
    this.coordinator,
    this.autoCommitDuration = kQuickScoreAutoCommitDuration,
    this.timerStartDebounce = kQuickScoreTimerStartDebounce,
    this.onCommit,
    this.onMediumImpact,
    this.onLightImpact,
    this.onSelectionTick,
    this.minPending,
  })  : _baseStep = baseStep > 0 ? baseStep : 1,
        state = ValueNotifier<QuickScoreState>(
          QuickScoreState(activeTierStep: baseStep > 0 ? baseStep : 1),
        ) {
    coordinator?.register(this);
  }

  final QuickScoreCoordinator? coordinator;
  final Duration autoCommitDuration;
  final Duration timerStartDebounce;
  final ValueChanged<int>? onCommit;
  final VoidCallback? onMediumImpact;
  final VoidCallback? onLightImpact;
  final VoidCallback? onSelectionTick;

  /// Optional lower bound for `pendingPoints` (used when negative scores are disallowed).
  int? minPending;

  int _baseStep;
  int get baseStep => _baseStep;

  set baseStep(int value) {
    final safe = value > 0 ? value : 1;
    if (_baseStep == safe) return;
    _baseStep = safe;
    if (!_disposed && !state.value.isScrubbing) {
      state.value = state.value.copyWith(activeTierStep: safe);
    }
  }

  final ValueNotifier<QuickScoreState> state;

  /// Incremented on each non-zero commit so the column header score can pulse.
  final ValueNotifier<int> commitPulse = ValueNotifier<int>(0);

  Timer? _autoCommitTimer;
  Timer? _timerStartDebounce;
  double _lastStepDy = 0.0;
  bool _hasLeftDeadZone = false;
  bool _disposed = false;

  bool get isDisposed => _disposed;
  bool get isActive => state.value.isActive;
  bool get isScrubbing => state.value.isScrubbing;
  int get pendingPoints => state.value.pendingPoints;
  bool get isTimerRunning => state.value.isTimerRunning;

  void _triggerMediumImpact() {
    if (onMediumImpact != null) {
      onMediumImpact!();
    } else {
      HapticFeedback.mediumImpact();
    }
  }

  void _triggerLightImpact() {
    if (onLightImpact != null) {
      onLightImpact!();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  void _triggerSelectionTick() {
    if (onSelectionTick != null) {
      onSelectionTick!();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  int _clampPending(int value) {
    final minVal = minPending;
    if (minVal != null && value < minVal) {
      return minVal;
    }
    return value;
  }

  void _cancelTimer() {
    _timerStartDebounce?.cancel();
    _timerStartDebounce = null;
    _autoCommitTimer?.cancel();
    _autoCommitTimer = null;
  }

  void _startAutoCommitTimer() {
    _cancelTimer();
    if (_disposed) return;

    if (timerStartDebounce <= Duration.zero) {
      _beginCountdown();
      return;
    }

    state.value = state.value.copyWith(
      isActive: true,
      isScrubbing: false,
      isTimerRunning: false,
    );
    _timerStartDebounce = Timer(timerStartDebounce, () {
      _timerStartDebounce = null;
      if (_disposed || !state.value.isActive) return;
      _beginCountdown();
    });
  }

  void _beginCountdown() {
    final nextGen = state.value.timerGeneration + 1;
    state.value = state.value.copyWith(
      isActive: true,
      isScrubbing: false,
      isTimerRunning: true,
      timerGeneration: nextGen,
    );
    _autoCommitTimer = Timer(autoCommitDuration, () {
      _autoCommitTimer = null;
      if (_disposed) return;
      commitNow();
    });
  }

  /// Starts scrubbing mode (`onLongPressStart` or immediate vertical drag).
  ///
  /// Preserves existing `pendingPoints` if this column was already active;
  /// otherwise starts at `0`. Commits any other active column immediately.
  /// When [isContinuation] is `true` (dragging an already-active column), uses
  /// a lighter selection tick instead of a medium impact.
  void beginScrubbing({bool isContinuation = false}) {
    if (_disposed) return;
    coordinator?.activate(this);
    _cancelTimer();
    _lastStepDy = 0.0;
    _hasLeftDeadZone = false;
    if (isContinuation) {
      _triggerSelectionTick();
    } else {
      _triggerMediumImpact();
    }

    final current = state.value;
    state.value = current.copyWith(
      isActive: true,
      isScrubbing: true,
      isTimerRunning: false,
      pendingPoints: current.isActive ? current.pendingPoints : 0,
      activeTierStep: _baseStep,
    );
  }

  /// Processes vertical offset relative to the long-press origin (`offsetFromOrigin.dy`).
  ///
  /// Moving up (`dy < 0`) adds points; moving down (`dy > 0`) subtracts points.
  void updateScrub(double dy) {
    if (_disposed || !state.value.isScrubbing) return;
    if (!_hasLeftDeadZone && dy.abs() < kQuickScoreDeadZone) {
      return;
    }
    _hasLeftDeadZone = true;

    final current = state.value;
    int nextPending = current.pendingPoints;
    double delta = dy - _lastStepDy;

    while (delta.abs() >= kQuickScorePixelsPerStep) {
      final int direction = delta < 0 ? 1 : -1;
      final double prevDy = _lastStepDy;
      final double sampleDy = prevDy +
          (delta < 0 ? -kQuickScorePixelsPerStep : kQuickScorePixelsPerStep);
      // Sample at the farther end of the interval so stepping across a tier
      // boundary and immediately reversing yields exact symmetric deltas.
      final double tierSampleDy =
          sampleDy.abs() >= prevDy.abs() ? sampleDy : prevDy;
      _lastStepDy = sampleDy;
      final int step = calculateStepForOffset(tierSampleDy, _baseStep);
      nextPending = _clampPending(nextPending + direction * step);
      delta = dy - _lastStepDy;
    }

    final int nextTierStep = calculateStepForOffset(dy, _baseStep);
    final bool changedPending = nextPending != current.pendingPoints;
    if (changedPending) {
      _triggerSelectionTick();
    }

    if (changedPending || nextTierStep != current.activeTierStep) {
      state.value = current.copyWith(
        pendingPoints: nextPending,
        activeTierStep: nextTierStep,
      );
    }
  }

  /// Ends scrubbing (`onLongPressEnd`). Starts the auto-commit timer when
  /// `pendingPoints != 0`, otherwise exits pending mode immediately.
  void endScrub() {
    if (_disposed || !state.value.isScrubbing) return;
    final current = state.value;
    if (current.pendingPoints != 0) {
      _startAutoCommitTimer();
    } else {
      cancel();
    }
  }

  /// Starts pending mode from a direct tap (when `requireLongPressForQuickScore` is `false`).
  void tapDirectStart() {
    if (_disposed) return;
    coordinator?.activate(this);
    final int initial = _clampPending(_baseStep);
    _triggerLightImpact();
    state.value = state.value.copyWith(
      isActive: true,
      isScrubbing: false,
      pendingPoints: initial,
      activeTierStep: _baseStep,
    );
    _startAutoCommitTimer();
  }

  /// Adjusts `pendingPoints` by `+baseStep` (upper half) or `-baseStep` (lower half)
  /// and resets the auto-commit timer.
  void tapAdjust({required bool isUpperHalf}) {
    if (_disposed || !state.value.isActive) return;
    coordinator?.activate(this);
    final int delta = isUpperHalf ? _baseStep : -_baseStep;
    final int nextPending = _clampPending(state.value.pendingPoints + delta);
    _triggerLightImpact();
    state.value = state.value.copyWith(
      pendingPoints: nextPending,
      activeTierStep: _baseStep,
    );
    _startAutoCommitTimer();
  }

  /// Immediately commits pending points (if non-zero), cancels the timer,
  /// and resets pending state. Returns the committed delta (`0` if nothing saved).
  int commitNow() {
    if (_disposed) return 0;
    _cancelTimer();
    coordinator?.clearIfActive(this);

    final current = state.value;
    if (!current.isActive) return 0;

    final int amount = current.pendingPoints;
    final bool hasDelta = amount != 0;
    final int nextCommitSeq =
        hasDelta ? current.commitSequence + 1 : current.commitSequence;

    state.value = QuickScoreState(
      isActive: false,
      isScrubbing: false,
      pendingPoints: 0,
      isTimerRunning: false,
      activeTierStep: _baseStep,
      timerGeneration: current.timerGeneration,
      commitSequence: nextCommitSeq,
      lastCommittedDelta: hasDelta ? amount : current.lastCommittedDelta,
    );

    if (hasDelta) {
      commitPulse.value = commitPulse.value + 1;
      onCommit?.call(amount);
    }
    return amount;
  }

  /// Cancels any active session and countdown timer without committing.
  void cancel() {
    _cancelTimer();
    coordinator?.clearIfActive(this);
    if (_disposed) return;

    final current = state.value;
    if (!current.isActive && !current.isScrubbing && !current.isTimerRunning) {
      return;
    }

    state.value = QuickScoreState(
      isActive: false,
      isScrubbing: false,
      pendingPoints: 0,
      isTimerRunning: false,
      activeTierStep: _baseStep,
      timerGeneration: current.timerGeneration,
      commitSequence: current.commitSequence,
      lastCommittedDelta: current.lastCommittedDelta,
    );
  }

  /// Cancels timers, unregisters from coordinator, and releases notifiers safely.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _cancelTimer();
    coordinator?.unregister(this);
    state.dispose();
    commitPulse.dispose();
  }
}
