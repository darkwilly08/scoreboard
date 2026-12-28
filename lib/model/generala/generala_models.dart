import 'package:anotador/model/team.dart';
import 'package:flutter/foundation.dart';

/// The 11 standard Argentine Generala scoring categories in sheet order.
enum GeneralaCategory {
  one('1', numberValue: 1),
  two('2', numberValue: 2),
  three('3', numberValue: 3),
  four('4', numberValue: 4),
  five('5', numberValue: 5),
  six('6', numberValue: 6),
  escalera('escalera', armadaValue: 20, servidaValue: 25),
  full('full', armadaValue: 30, servidaValue: 35),
  poker('poker', armadaValue: 40, servidaValue: 45),
  generala('generala', armadaValue: 50, servidaValue: 55),
  doble('doble', armadaValue: 100, servidaValue: 105);

  const GeneralaCategory(
    this.storageKey, {
    this.numberValue,
    this.armadaValue,
    this.servidaValue,
  });

  final String storageKey;
  final int? numberValue;
  final int? armadaValue;
  final int? servidaValue;

  bool get isNumber => numberValue != null;
  bool get isMajor => !isNumber;

  /// Full cyclic sequence of values when tapping a cell repeatedly.
  ///
  /// - Numbers: empty → 1×N → 2×N → 3×N → 4×N → 5×N → crossed → empty
  /// - Majors:  empty → armada → servida → crossed → empty
  List<GeneralaCellValue> get cycleSequence {
    if (isNumber) {
      final n = numberValue!;
      return [
        const GeneralaCellValue.empty(),
        GeneralaCellValue.scored(n),
        GeneralaCellValue.scored(n * 2),
        GeneralaCellValue.scored(n * 3),
        GeneralaCellValue.scored(n * 4),
        GeneralaCellValue.scored(n * 5),
        const GeneralaCellValue.crossed(),
      ];
    }
    return [
      const GeneralaCellValue.empty(),
      GeneralaCellValue.scored(armadaValue!),
      GeneralaCellValue.scored(servidaValue!, isServida: true),
      const GeneralaCellValue.crossed(),
    ];
  }

  GeneralaCellValue nextValue(GeneralaCellValue current) {
    final seq = cycleSequence;
    final idx = seq.indexOf(current);
    if (idx < 0) return seq[1];
    return seq[(idx + 1) % seq.length];
  }

  static GeneralaCategory? fromStorageKey(String key) {
    for (final category in GeneralaCategory.values) {
      if (category.storageKey == key) return category;
    }
    return null;
  }
}

enum GeneralaCellState {
  empty,
  scored,
  crossed,
}

/// Immutable value stored in a single Generala sheet cell.
@immutable
class GeneralaCellValue {
  const GeneralaCellValue.empty()
      : state = GeneralaCellState.empty,
        score = null,
        isServida = false;

  const GeneralaCellValue.scored(int value, {this.isServida = false})
      : state = GeneralaCellState.scored,
        score = value;

  const GeneralaCellValue.crossed()
      : state = GeneralaCellState.crossed,
        score = null,
        isServida = false;

  final GeneralaCellState state;
  final int? score;
  final bool isServida;

  bool get isEmpty => state == GeneralaCellState.empty;
  bool get isScored => state == GeneralaCellState.scored;
  bool get isCrossed => state == GeneralaCellState.crossed;
  bool get isFilled => !isEmpty;
  int get points => state == GeneralaCellState.scored ? (score ?? 0) : 0;

  /// Sentinel stored in SQLite for crossed-out (`✕`) cells.
  static const int crossedDbValue = -1;

  int get dbValue {
    switch (state) {
      case GeneralaCellState.scored:
        return score ?? 0;
      case GeneralaCellState.crossed:
        return crossedDbValue;
      case GeneralaCellState.empty:
        return 0;
    }
  }

  factory GeneralaCellValue.fromDb({
    required int value,
    required bool isServida,
  }) {
    if (value == crossedDbValue) {
      return const GeneralaCellValue.crossed();
    }
    return GeneralaCellValue.scored(value, isServida: isServida);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GeneralaCellValue &&
        other.state == state &&
        other.score == score &&
        other.isServida == isServida;
  }

  @override
  int get hashCode => Object.hash(state, score, isServida);

  @override
  String toString() {
    switch (state) {
      case GeneralaCellState.empty:
        return 'empty';
      case GeneralaCellState.crossed:
        return 'crossed';
      case GeneralaCellState.scored:
        return isServida ? '$score*' : '$score';
    }
  }
}

/// Snapshot of a committed cell edit used by the undo stack.
@immutable
class GeneralaCellMove {
  const GeneralaCellMove({
    required this.playerIndex,
    required this.category,
    required this.previousValue,
    required this.newValue,
    required this.previousActivePlayerIndex,
    required this.wasOutOfTurn,
    required this.previousServidaCelebrated,
    required this.previousContinueAfterServida,
    required this.previousCompleted,
  });

  final int playerIndex;
  final GeneralaCategory category;
  final GeneralaCellValue previousValue;
  final GeneralaCellValue newValue;
  final int previousActivePlayerIndex;
  final bool wasOutOfTurn;
  final bool previousServidaCelebrated;
  final bool previousContinueAfterServida;
  final bool previousCompleted;
}

enum GeneralaEndType {
  servida,
  completed,
}

@immutable
class GeneralaEndEvent {
  const GeneralaEndEvent({
    required this.type,
    required this.winnerIndex,
  });

  final GeneralaEndType type;
  final int winnerIndex;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GeneralaEndEvent &&
        other.type == type &&
        other.winnerIndex == winnerIndex;
  }

  @override
  int get hashCode => Object.hash(type, winnerIndex);
}

@immutable
class GeneralaStanding {
  const GeneralaStanding({
    required this.playerIndex,
    required this.team,
    required this.totalScore,
    required this.rank,
    required this.isWinner,
  });

  final int playerIndex;
  final Team team;
  final int totalScore;
  final int rank;
  final bool isWinner;
}
