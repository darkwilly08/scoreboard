import 'dart:async';
import 'dart:math' as math;

import 'package:anotador/model/generala/generala_models.dart';
import 'package:anotador/model/match.dart';
import 'package:anotador/model/match_status.dart';
import 'package:anotador/model/team.dart';
import 'package:anotador/model/team_status.dart';
import 'package:anotador/repositories/generala_repository.dart';
import 'package:flutter/foundation.dart';

class _PendingEdit {
  const _PendingEdit({
    required this.playerIndex,
    required this.category,
    required this.originalValue,
    required this.previousActivePlayerIndex,
    required this.isActiveColumnTap,
    required this.tapVersion,
  });

  final int playerIndex;
  final GeneralaCategory category;
  final GeneralaCellValue originalValue;
  final int previousActivePlayerIndex;
  final bool isActiveColumnTap;
  final int tapVersion;

  _PendingEdit bumpVersion() => _PendingEdit(
        playerIndex: playerIndex,
        category: category,
        originalValue: originalValue,
        previousActivePlayerIndex: previousActivePlayerIndex,
        isActiveColumnTap: isActiveColumnTap,
        tapVersion: tapVersion + 1,
      );
}

/// Manages a live Generala sheet match with surgical change notification,
/// debounced cyclic taps, long-press crossing, undo stack, safe Generala
/// Servida detection, and SQLite persistence.
class GeneralaController extends ChangeNotifier {
  GeneralaController({
    required this.match,
    GeneralaStore? store,
    this.debounceDuration = const Duration(milliseconds: 1200),
    this.onCommitFeedback,
    this.onMatchEnded,
  })  : _store = store ?? const GeneralaRepository(),
        players = List<Team>.unmodifiable(match.teams ?? const <Team>[]) {
    _board = List<Map<GeneralaCategory, GeneralaCellValue>>.generate(
      players.length,
      (_) => <GeneralaCategory, GeneralaCellValue>{},
    );
    _totals = List<int>.filled(players.length, 0);
    _filledCounts = List<int>.filled(players.length, 0);
    _isCompleted = match.status.id == MatchStatus.ENDED;
  }

  final Match match;
  final List<Team> players;
  final GeneralaStore _store;
  final Duration debounceDuration;

  /// Invoked when a debounced edit locks in (for `HapticFeedback.lightImpact`).
  final VoidCallback? onCommitFeedback;

  /// Invoked when the match transitions to completed or Generala Servida so
  /// the owning MatchController / GameController stats can refresh.
  final VoidCallback? onMatchEnded;

  late List<Map<GeneralaCategory, GeneralaCellValue>> _board;
  late List<int> _totals;
  late List<int> _filledCounts;

  final List<GeneralaCellMove> _undoStack = <GeneralaCellMove>[];
  Timer? _debounceTimer;
  _PendingEdit? _pending;

  int _activePlayerIndex = 0;
  bool _isLoading = false;
  bool _isCompleted = false;
  bool _servidaCelebrated = false;
  bool _continueAfterServida = false;
  GeneralaEndEvent? _pendingEndEvent;
  bool _disposed = false;

  int get playerCount => players.length;
  int get activePlayerIndex => _activePlayerIndex;
  bool get isLoading => _isLoading;
  bool get isCompleted => _isCompleted;
  bool get canUndo => _pending != null || _undoStack.isNotEmpty;
  bool get hasPendingEdit => _pending != null;
  int get pendingPlayerIndex => _pending?.playerIndex ?? -1;
  GeneralaCategory? get pendingCategory => _pending?.category;
  int get pendingTapVersion => _pending?.tapVersion ?? 0;
  GeneralaEndEvent? get pendingEndEvent => _pendingEndEvent;

  int get totalCellsCount => players.length * GeneralaCategory.values.length;
  int get filledCellsCount {
    var sum = 0;
    for (final c in _filledCounts) {
      sum += c;
    }
    return sum;
  }

  int get currentRound {
    if (players.isEmpty) return 1;
    final maxCategories = GeneralaCategory.values.length;
    final filled = _filledCounts[_activePlayerIndex];
    return math.min(maxCategories, filled + 1);
  }

  GeneralaCellValue cellValue(int playerIndex, GeneralaCategory category) {
    if (playerIndex < 0 || playerIndex >= _board.length) {
      return const GeneralaCellValue.empty();
    }
    return _board[playerIndex][category] ?? const GeneralaCellValue.empty();
  }

  int totalScore(int playerIndex) {
    if (playerIndex < 0 || playerIndex >= _totals.length) return 0;
    return _totals[playerIndex];
  }

  bool isPlayerComplete(int playerIndex) {
    if (playerIndex < 0 || playerIndex >= _filledCounts.length) return true;
    return _filledCounts[playerIndex] >= GeneralaCategory.values.length;
  }

  bool isPendingCell(int playerIndex, GeneralaCategory category) {
    final p = _pending;
    return p != null && p.playerIndex == playerIndex && p.category == category;
  }

  bool isLeader(int playerIndex) {
    if (players.isEmpty) return false;
    final score = totalScore(playerIndex);
    if (score <= 0) return false;
    for (var i = 0; i < _totals.length; i++) {
      if (_totals[i] > score) return false;
    }
    return true;
  }

  Set<int> get leaderIndices {
    if (players.isEmpty) return const <int>{};
    var maxScore = 0;
    for (final score in _totals) {
      if (score > maxScore) maxScore = score;
    }
    if (maxScore <= 0) return const <int>{};
    return {
      for (var i = 0; i < _totals.length; i++)
        if (_totals[i] == maxScore) i,
    };
  }

  List<GeneralaStanding> buildStandings({int? forcedWinnerIndex}) {
    final indices = List<int>.generate(players.length, (i) => i);
    indices.sort((a, b) {
      if (forcedWinnerIndex != null) {
        if (a == forcedWinnerIndex) return -1;
        if (b == forcedWinnerIndex) return 1;
      }
      final scoreDiff = _totals[b].compareTo(_totals[a]);
      if (scoreDiff != 0) return scoreDiff;
      return a.compareTo(b);
    });

    final standings = <GeneralaStanding>[];
    final maxScore = indices.isEmpty ? 0 : _totals[indices.first];
    var currentRank = 1;

    for (var pos = 0; pos < indices.length; pos++) {
      final idx = indices[pos];
      final score = _totals[idx];
      if (forcedWinnerIndex != null) {
        currentRank = pos + 1;
      } else if (pos > 0 && score < _totals[indices[pos - 1]]) {
        currentRank = pos + 1;
      }

      final isWinner = forcedWinnerIndex != null
          ? idx == forcedWinnerIndex
          : (score == maxScore && _totals.isNotEmpty);

      standings.add(
        GeneralaStanding(
          playerIndex: idx,
          team: players[idx],
          totalScore: score,
          rank: currentRank,
          isWinner: isWinner,
        ),
      );
    }
    return standings;
  }

  /// Hydrates existing cells from SQLite when resuming a saved match.
  Future<void> load() async {
    final matchId = match.id;
    if (matchId == null || _disposed) return;

    _isLoading = true;
    notifyListeners();

    try {
      final stored = await _store.loadMatchCells(matchId);
      if (_disposed) return;

      for (var i = 0; i < players.length; i++) {
        final teamId = players[i].id;
        final cells = teamId != null ? stored[teamId] : null;
        _board[i] = cells != null
            ? Map<GeneralaCategory, GeneralaCellValue>.from(cells)
            : <GeneralaCategory, GeneralaCellValue>{};
        _recomputePlayerMetrics(i);
      }

      // Restore whether a Generala Servida was already recorded.
      final hasServida = _board.any((map) {
        final gen = map[GeneralaCategory.generala];
        return gen != null && gen.isScored && gen.isServida;
      });
      if (hasServida && match.status.id != MatchStatus.ENDED) {
        _servidaCelebrated = true;
        _continueAfterServida = true;
      }

      _isCompleted =
          players.isNotEmpty && filledCellsCount >= totalCellsCount;
      _activePlayerIndex = _inferNextActivePlayer();
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Cycles the tapped cell immediately and schedules a debounced commit.
  ///
  /// Generala Servida is intentionally NEVER evaluated here; it is checked
  /// only once the edit commits after [debounceDuration] or when another cell
  /// is tapped.
  void tapCell(int playerIndex, GeneralaCategory category) {
    if (_disposed || playerIndex < 0 || playerIndex >= players.length) return;

    final existingPending = _pending;
    if (existingPending != null) {
      if (existingPending.playerIndex == playerIndex &&
          existingPending.category == category) {
        // Same cell tapped again within debounce window: cycle and reset timer.
        final next = category.nextValue(cellValue(playerIndex, category));
        _setCellInMemory(playerIndex, category, next);
        _pending = existingPending.bumpVersion();
        _restartDebounceTimer();
        _safeNotify();
        return;
      }

      // A different cell was tapped: commit the pending edit immediately first.
      final advance = existingPending.isActiveColumnTap &&
          existingPending.playerIndex != playerIndex;
      _commitPendingInternal(
        advanceTurnIfActive: advance,
        notify: false,
        playFeedback: true,
      );
    }

    final original = cellValue(playerIndex, category);
    final next = category.nextValue(original);
    final isActiveTap = playerIndex == _activePlayerIndex;

    _setCellInMemory(playerIndex, category, next);
    _pending = _PendingEdit(
      playerIndex: playerIndex,
      category: category,
      originalValue: original,
      previousActivePlayerIndex: _activePlayerIndex,
      isActiveColumnTap: isActiveTap,
      tapVersion: 1,
    );
    _restartDebounceTimer();
    _safeNotify();
  }

  /// Immediately crosses out an empty cell (`✕`) without debounce delay.
  ///
  /// Returns `true` if the cell was empty and crossed out, `false` otherwise.
  bool crossEmptyCell(int playerIndex, GeneralaCategory category) {
    if (_disposed || playerIndex < 0 || playerIndex >= players.length) {
      return false;
    }

    final existingPending = _pending;
    if (existingPending != null &&
        (existingPending.playerIndex != playerIndex ||
            existingPending.category != category)) {
      _commitPendingInternal(
        advanceTurnIfActive: existingPending.isActiveColumnTap,
        notify: false,
        playFeedback: false,
      );
    }

    final current = cellValue(playerIndex, category);
    // Allow crossing only if currently empty (or if pending edit started empty).
    if (!current.isEmpty) {
      return false;
    }

    _cancelDebounceTimer();
    final previousActive = _activePlayerIndex;
    final wasOutOfTurn = playerIndex != _activePlayerIndex;
    final previousServida = _servidaCelebrated;
    final previousContinue = _continueAfterServida;
    final previousCompleted = _isCompleted;

    _pending = null;
    const crossed = GeneralaCellValue.crossed();
    _setCellInMemory(playerIndex, category, crossed);

    _undoStack.add(
      GeneralaCellMove(
        playerIndex: playerIndex,
        category: category,
        previousValue: current,
        newValue: crossed,
        previousActivePlayerIndex: previousActive,
        wasOutOfTurn: wasOutOfTurn,
        previousServidaCelebrated: previousServida,
        previousContinueAfterServida: previousContinue,
        previousCompleted: previousCompleted,
      ),
    );

    _persistCellAndSyncStatus(playerIndex, category, crossed);

    final completed = _checkAndHandleBoardCompleted();
    if (!completed && !wasOutOfTurn) {
      _advanceActivePlayerFrom(playerIndex);
    }

    _safeNotify();
    return true;
  }

  /// Immediately flushes any pending debounced edit (e.g. before exiting).
  void flushPending() {
    if (_pending == null || _disposed) return;
    _commitPendingInternal(
      advanceTurnIfActive: _pending!.isActiveColumnTap,
      notify: true,
      playFeedback: false,
    );
  }

  /// Reverts the active pending edit, or pops the last committed move.
  bool undo() {
    if (_disposed) return false;

    final pending = _pending;
    if (pending != null) {
      _cancelDebounceTimer();
      _setCellInMemory(
        pending.playerIndex,
        pending.category,
        pending.originalValue,
      );
      _pending = null;
      _safeNotify();
      return true;
    }

    if (_undoStack.isEmpty) return false;

    final move = _undoStack.removeLast();
    _setCellInMemory(move.playerIndex, move.category, move.previousValue);
    _activePlayerIndex = move.previousActivePlayerIndex;
    _servidaCelebrated = move.previousServidaCelebrated;
    _continueAfterServida = move.previousContinueAfterServida;

    final wasCompleted = _isCompleted;
    _isCompleted = move.previousCompleted;
    _pendingEndEvent = null;

    _persistCellAndSyncStatus(
      move.playerIndex,
      move.category,
      move.previousValue,
      reopenIfCompleted: wasCompleted && !_isCompleted,
    );

    _safeNotify();
    return true;
  }

  /// Consumes the latest end-of-game or Generala Servida event after the UI
  /// displays the celebration sheet.
  GeneralaEndEvent? consumeEndEvent() {
    final event = _pendingEndEvent;
    _pendingEndEvent = null;
    return event;
  }

  /// Marks that the table chose "Seguir jugando" after a Generala Servida.
  void continueAfterServida() {
    _continueAfterServida = true;
    _servidaCelebrated = true;
    final matchId = match.id;
    if (matchId != null && !_isCompleted) {
      match.status.id = MatchStatus.IN_PROGRES;
      match.endAt = null;
      unawaited(_store.reopenMatch(matchId: matchId, teams: players));
    }
    _safeNotify();
  }

  /// Resets the current sheet completely while preserving the same players.
  /// Prefer starting a new Match via [MatchController] when persisting a
  /// fresh rematch to history.
  Future<void> clearBoard() async {
    _cancelDebounceTimer();
    _pending = null;
    _undoStack.clear();
    _servidaCelebrated = false;
    _continueAfterServida = false;
    _isCompleted = false;
    _pendingEndEvent = null;
    _activePlayerIndex = 0;

    for (var i = 0; i < players.length; i++) {
      _board[i].clear();
      _totals[i] = 0;
      _filledCounts[i] = 0;
      players[i].status.id = TeamStatus.PLAYING;
      players[i].scoreList
        ..clear()
        ..add(0);
    }

    final matchId = match.id;
    if (matchId != null) {
      await _store.clearMatchCells(matchId);
      await _store.reopenMatch(matchId: matchId, teams: players);
    }
    match.status.id = MatchStatus.IN_PROGRES;
    match.endAt = null;
    _safeNotify();
  }

  void _restartDebounceTimer() {
    _cancelDebounceTimer();
    _debounceTimer = Timer(debounceDuration, () {
      if (_disposed || _pending == null) return;
      _commitPendingInternal(
        advanceTurnIfActive: _pending!.isActiveColumnTap,
        notify: true,
        playFeedback: true,
      );
    });
  }

  void _cancelDebounceTimer() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
  }

  void _commitPendingInternal({
    required bool advanceTurnIfActive,
    required bool notify,
    required bool playFeedback,
  }) {
    _cancelDebounceTimer();
    final pending = _pending;
    if (pending == null) return;
    _pending = null;

    final finalValue = cellValue(pending.playerIndex, pending.category);
    if (finalValue == pending.originalValue) {
      // Player cycled all the way back to the original value: no-op.
      if (notify) _safeNotify();
      return;
    }

    final wasOutOfTurn = !pending.isActiveColumnTap;
    final previousServida = _servidaCelebrated;
    final previousContinue = _continueAfterServida;
    final previousCompleted = _isCompleted;

    _undoStack.add(
      GeneralaCellMove(
        playerIndex: pending.playerIndex,
        category: pending.category,
        previousValue: pending.originalValue,
        newValue: finalValue,
        previousActivePlayerIndex: pending.previousActivePlayerIndex,
        wasOutOfTurn: wasOutOfTurn,
        previousServidaCelebrated: previousServida,
        previousContinueAfterServida: previousContinue,
        previousCompleted: previousCompleted,
      ),
    );

    // If user cleared/changed an existing Generala Servida, allow re-trigger.
    if (pending.category == GeneralaCategory.generala &&
        pending.originalValue.isScored &&
        pending.originalValue.isServida &&
        !(finalValue.isScored && finalValue.isServida)) {
      _servidaCelebrated = false;
      _continueAfterServida = false;
    }

    _persistCellAndSyncStatus(
      pending.playerIndex,
      pending.category,
      finalValue,
    );

    // SAFE GENERALA SERVIDA CHECK: only evaluated here after commit!
    final isConfirmedGeneralaServida =
        pending.category == GeneralaCategory.generala &&
            finalValue.isScored &&
            finalValue.isServida &&
            !_continueAfterServida &&
            !_servidaCelebrated;

    final completed = _checkAndHandleBoardCompleted(
      suppressEvent: isConfirmedGeneralaServida,
    );

    if (isConfirmedGeneralaServida) {
      _servidaCelebrated = true;
      _pendingEndEvent = GeneralaEndEvent(
        type: GeneralaEndType.servida,
        winnerIndex: pending.playerIndex,
      );
      _persistMatchFinished(forcedWinnerIndex: pending.playerIndex);
    }

    if (!completed && advanceTurnIfActive && !isConfirmedGeneralaServida) {
      _advanceActivePlayerFrom(pending.playerIndex);
    }

    if (playFeedback) {
      onCommitFeedback?.call();
    }
    if (notify) {
      _safeNotify();
    }
  }

  void _setCellInMemory(
    int playerIndex,
    GeneralaCategory category,
    GeneralaCellValue value,
  ) {
    if (value.isEmpty) {
      _board[playerIndex].remove(category);
    } else {
      _board[playerIndex][category] = value;
    }
    _recomputePlayerMetrics(playerIndex);
  }

  void _recomputePlayerMetrics(int playerIndex) {
    final map = _board[playerIndex];
    var total = 0;
    var filled = 0;
    for (final val in map.values) {
      if (val.isFilled) filled++;
      total += val.points;
    }
    _totals[playerIndex] = total;
    _filledCounts[playerIndex] = filled;
    players[playerIndex].scoreList
      ..clear()
      ..add(total);
  }

  bool _checkAndHandleBoardCompleted({bool suppressEvent = false}) {
    if (players.isEmpty) return false;
    final allFilled = filledCellsCount >= totalCellsCount;
    if (allFilled && !_isCompleted) {
      _isCompleted = true;
      final leaders = leaderIndices;
      final winnerIdx = leaders.isEmpty
          ? 0
          : (leaders.toList()..sort()).first;
      if (!suppressEvent) {
        _pendingEndEvent = GeneralaEndEvent(
          type: GeneralaEndType.completed,
          winnerIndex: winnerIdx,
        );
      }
      _persistMatchFinished();
      return true;
    }
    if (!allFilled && _isCompleted) {
      _isCompleted = false;
    }
    return allFilled;
  }

  void _advanceActivePlayerFrom(int fromIndex) {
    if (players.isEmpty) return;
    for (var offset = 1; offset <= players.length; offset++) {
      final candidate = (fromIndex + offset) % players.length;
      if (!isPlayerComplete(candidate)) {
        _activePlayerIndex = candidate;
        return;
      }
    }
  }

  int _inferNextActivePlayer() {
    if (players.isEmpty) return 0;
    var minFilled = GeneralaCategory.values.length + 1;
    var chosen = 0;
    for (var i = 0; i < players.length; i++) {
      final count = _filledCounts[i];
      if (count < GeneralaCategory.values.length && count < minFilled) {
        minFilled = count;
        chosen = i;
      }
    }
    return chosen;
  }

  void _persistCellAndSyncStatus(
    int playerIndex,
    GeneralaCategory category,
    GeneralaCellValue value, {
    bool reopenIfCompleted = false,
  }) {
    final matchId = match.id;
    final teamId = players[playerIndex].id;
    if (matchId == null || teamId == null) return;

    unawaited(
      _store.saveCell(
        matchId: matchId,
        teamId: teamId,
        category: category,
        value: value,
        teamTotal: _totals[playerIndex],
      ),
    );

    if (reopenIfCompleted) {
      match.status.id = MatchStatus.IN_PROGRES;
      match.endAt = null;
      for (final team in players) {
        team.status.id = TeamStatus.PLAYING;
      }
      unawaited(_store.reopenMatch(matchId: matchId, teams: players));
    } else if (match.status.id == MatchStatus.CREATED) {
      match.status.id = MatchStatus.IN_PROGRES;
      unawaited(_store.markMatchInProgress(matchId));
    }
  }

  void _persistMatchFinished({int? forcedWinnerIndex}) {
    final winners = forcedWinnerIndex != null
        ? <int>{forcedWinnerIndex}
        : leaderIndices;

    for (var i = 0; i < players.length; i++) {
      players[i].status.id =
          winners.contains(i) ? TeamStatus.WON : TeamStatus.LOST;
    }
    match.status.id = MatchStatus.ENDED;
    match.endAt = DateTime.now();

    final matchId = match.id;
    if (matchId != null) {
      unawaited(
        _store
            .finishMatch(
              matchId: matchId,
              teams: players,
              totals: List<int>.from(_totals),
              winnerIndices: winners,
            )
            .then((_) => onMatchEnded?.call()),
      );
    } else {
      onMatchEnded?.call();
    }
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelDebounceTimer();
    super.dispose();
  }
}
