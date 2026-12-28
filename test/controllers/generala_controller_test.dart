import 'package:anotador/controllers/generala_controller.dart';
import 'package:anotador/model/generala/generala_models.dart';
import 'package:anotador/model/generala_game.dart';
import 'package:anotador/model/match.dart';
import 'package:anotador/model/match_status.dart';
import 'package:anotador/model/team.dart';
import 'package:anotador/model/user.dart';
import 'package:anotador/repositories/generala_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGeneralaStore implements GeneralaStore {
  final Map<int, Map<GeneralaCategory, GeneralaCellValue>> savedCells = {};
  final Map<int, int> teamTotals = {};
  int finishCalls = 0;
  int reopenCalls = 0;
  int clearCalls = 0;
  Set<int> lastWinnerIndices = {};

  @override
  Future<void> clearMatchCells(int matchId) async {
    clearCalls++;
    savedCells.clear();
    teamTotals.clear();
  }

  @override
  Future<void> finishMatch({
    required int matchId,
    required List<Team> teams,
    required List<int> totals,
    required Set<int> winnerIndices,
  }) async {
    finishCalls++;
    lastWinnerIndices = winnerIndices;
  }

  @override
  Future<Map<int, Map<GeneralaCategory, GeneralaCellValue>>> loadMatchCells(
    int matchId,
  ) async {
    return {
      for (final entry in savedCells.entries)
        entry.key: Map<GeneralaCategory, GeneralaCellValue>.from(entry.value),
    };
  }

  @override
  Future<void> markMatchInProgress(int matchId) async {}

  @override
  Future<void> reopenMatch({
    required int matchId,
    required List<Team> teams,
  }) async {
    reopenCalls++;
  }

  @override
  Future<void> saveCell({
    required int matchId,
    required int teamId,
    required GeneralaCategory category,
    required GeneralaCellValue value,
    required int teamTotal,
  }) async {
    if (value.isEmpty) {
      savedCells[teamId]?.remove(category);
    } else {
      savedCells.putIfAbsent(teamId, () => {})[category] = value;
    }
    teamTotals[teamId] = teamTotal;
  }
}

Match _buildMatch(List<String> names, {int id = 1}) {
  final users = [
    for (var i = 0; i < names.length; i++)
      User(id: i, name: names[i], initial: names[i][0], favorite: false),
  ];
  final teams = Team.createTeam(users, oneTeamPerUser: true);
  for (var i = 0; i < teams.length; i++) {
    teams[i].id = 100 + i;
  }
  return Match(
    id: id,
    game: GeneralaGame(id: 99, name: 'Generala'),
    createdAt: DateTime(2026, 12, 27),
    updatedAt: DateTime(2026, 12, 27),
    statusId: MatchStatus.CREATED,
    isFFA: true,
    teams: teams,
  );
}

void main() {
  group('GeneralaController', () {
    test('cycles number category through 1xN..5xN -> crossed -> empty', () {
      final controller = GeneralaController(
        match: _buildMatch(['Ana', 'Beto']),
        store: _FakeGeneralaStore(),
        debounceDuration: const Duration(milliseconds: 200),
      );
      addTearDown(controller.dispose);

      const expected = <GeneralaCellValue>[
        GeneralaCellValue.scored(3),
        GeneralaCellValue.scored(6),
        GeneralaCellValue.scored(9),
        GeneralaCellValue.scored(12),
        GeneralaCellValue.scored(15),
        GeneralaCellValue.crossed(),
        GeneralaCellValue.empty(),
      ];

      for (final value in expected) {
        controller.tapCell(0, GeneralaCategory.three);
        expect(controller.cellValue(0, GeneralaCategory.three), value);
        // Active player must stay on 0 during rapid taps
        expect(controller.activePlayerIndex, 0);
      }
    });

    test('cycles all major categories through armada -> servida -> crossed -> empty', () {
      final controller = GeneralaController(
        match: _buildMatch(['Ana', 'Beto']),
        store: _FakeGeneralaStore(),
        debounceDuration: const Duration(milliseconds: 200),
      );
      addTearDown(controller.dispose);

      final majors = <GeneralaCategory, (int, int)>{
        GeneralaCategory.escalera: (20, 25),
        GeneralaCategory.full: (30, 35),
        GeneralaCategory.poker: (40, 45),
        GeneralaCategory.generala: (50, 55),
        GeneralaCategory.doble: (100, 105),
      };

      for (final entry in majors.entries) {
        final category = entry.key;
        final (armada, servida) = entry.value;

        controller.tapCell(0, category);
        expect(
          controller.cellValue(0, category),
          GeneralaCellValue.scored(armada),
        );

        controller.tapCell(0, category);
        expect(
          controller.cellValue(0, category),
          GeneralaCellValue.scored(servida, isServida: true),
        );

        controller.tapCell(0, category);
        expect(
          controller.cellValue(0, category),
          const GeneralaCellValue.crossed(),
        );

        controller.tapCell(0, category);
        expect(
          controller.cellValue(0, category),
          const GeneralaCellValue.empty(),
        );
      }
    });

    test('debounces commit, fires feedback, and advances active player turn', () async {
      var commits = 0;
      final store = _FakeGeneralaStore();
      final controller = GeneralaController(
        match: _buildMatch(['Ana', 'Beto', 'Cami']),
        store: store,
        debounceDuration: const Duration(milliseconds: 80),
        onCommitFeedback: () => commits++,
      );
      addTearDown(controller.dispose);

      controller.tapCell(0, GeneralaCategory.full);
      controller.tapCell(0, GeneralaCategory.full); // 35 servida
      expect(controller.activePlayerIndex, 0);
      expect(controller.isPendingCell(0, GeneralaCategory.full), isTrue);
      expect(commits, 0);

      await Future<void>.delayed(const Duration(milliseconds: 140));

      expect(controller.hasPendingEdit, isFalse);
      expect(controller.activePlayerIndex, 1);
      expect(commits, 1);
      expect(controller.totalScore(0), 35);
      expect(
        store.savedCells[100]?[GeneralaCategory.full],
        const GeneralaCellValue.scored(35, isServida: true),
      );
    });

    test('3 rapid taps on Generala to cross out do NOT trigger Generala Servida', () async {
      final store = _FakeGeneralaStore();
      final controller = GeneralaController(
        match: _buildMatch(['Ana', 'Beto']),
        store: store,
        debounceDuration: const Duration(milliseconds: 80),
      );
      addTearDown(controller.dispose);

      controller.tapCell(0, GeneralaCategory.generala); // 50
      expect(controller.pendingEndEvent, isNull);
      controller.tapCell(0, GeneralaCategory.generala); // 55 servida (still pending!)
      expect(controller.pendingEndEvent, isNull);
      controller.tapCell(0, GeneralaCategory.generala); // crossed
      expect(controller.pendingEndEvent, isNull);

      await Future<void>.delayed(const Duration(milliseconds: 140));

      expect(controller.cellValue(0, GeneralaCategory.generala).isCrossed, isTrue);
      expect(controller.pendingEndEvent, isNull);
      expect(controller.isCompleted, isFalse);
      expect(store.finishCalls, 0);
      expect(controller.activePlayerIndex, 1);
    });

    test('2 taps on Generala confirmed after debounce DO trigger Generala Servida', () async {
      final store = _FakeGeneralaStore();
      final controller = GeneralaController(
        match: _buildMatch(['Ana', 'Beto']),
        store: store,
        debounceDuration: const Duration(milliseconds: 80),
      );
      addTearDown(controller.dispose);

      controller.tapCell(0, GeneralaCategory.generala); // 50
      controller.tapCell(0, GeneralaCategory.generala); // 55 servida
      expect(controller.pendingEndEvent, isNull);

      await Future<void>.delayed(const Duration(milliseconds: 140));

      expect(
        controller.pendingEndEvent,
        const GeneralaEndEvent(type: GeneralaEndType.servida, winnerIndex: 0),
      );
      expect(store.finishCalls, 1);
      expect(store.lastWinnerIndices, {0});

      controller.consumeEndEvent();
      controller.continueAfterServida();
      expect(store.reopenCalls, 1);
      expect(controller.pendingEndEvent, isNull);
    });

    test('tapping another column commits pending edit immediately and advances turn', () {
      final controller = GeneralaController(
        match: _buildMatch(['Ana', 'Beto', 'Cami']),
        store: _FakeGeneralaStore(),
        debounceDuration: const Duration(seconds: 5),
      );
      addTearDown(controller.dispose);

      controller.tapCell(0, GeneralaCategory.six); // pending on Ana (6)
      expect(controller.activePlayerIndex, 0);

      // Tap Cami's column (out-of-turn edit): Ana's 6 locks in, turn goes to Beto (1).
      controller.tapCell(2, GeneralaCategory.escalera);
      expect(controller.isPendingCell(0, GeneralaCategory.six), isFalse);
      expect(controller.activePlayerIndex, 1);
      expect(controller.totalScore(0), 6);
      expect(controller.totalScore(2), 20);
      controller.flushPending();
      // Cami was out of turn, so Beto MUST remain active!
      expect(controller.activePlayerIndex, 1);
    });

    test('long-press crosses out only empty cells immediately', () {
      final controller = GeneralaController(
        match: _buildMatch(['Ana', 'Beto']),
        store: _FakeGeneralaStore(),
        debounceDuration: const Duration(seconds: 5),
      );
      addTearDown(controller.dispose);

      // Cross empty cell on active player -> immediate cross + turn advance
      expect(controller.crossEmptyCell(0, GeneralaCategory.doble), isTrue);
      expect(controller.cellValue(0, GeneralaCategory.doble).isCrossed, isTrue);
      expect(controller.activePlayerIndex, 1);

      // Already crossed -> ignored
      expect(controller.crossEmptyCell(0, GeneralaCategory.doble), isFalse);

      // Out-of-turn empty cell -> crossed without changing active turn
      expect(controller.crossEmptyCell(0, GeneralaCategory.poker), isTrue);
      expect(controller.cellValue(0, GeneralaCategory.poker).isCrossed, isTrue);
      expect(controller.activePlayerIndex, 1);
    });

    test('undo reverts pending edit first, then pops committed moves', () {
      final controller = GeneralaController(
        match: _buildMatch(['Ana', 'Beto']),
        store: _FakeGeneralaStore(),
        debounceDuration: const Duration(seconds: 5),
      );
      addTearDown(controller.dispose);

      expect(controller.canUndo, isFalse);

      // Commit Ana's move
      controller.tapCell(0, GeneralaCategory.five);
      controller.flushPending();
      expect(controller.totalScore(0), 5);
      expect(controller.activePlayerIndex, 1);

      // Start pending edit on Beto
      controller.tapCell(1, GeneralaCategory.poker);
      expect(controller.totalScore(1), 40);

      // First Undo cancels Beto's pending edit without touching Ana
      expect(controller.undo(), isTrue);
      expect(controller.totalScore(1), 0);
      expect(controller.totalScore(0), 5);
      expect(controller.activePlayerIndex, 1);

      // Second Undo reverts Ana's committed move and restores turn to Ana
      expect(controller.undo(), isTrue);
      expect(controller.totalScore(0), 0);
      expect(controller.activePlayerIndex, 0);
      expect(controller.canUndo, isFalse);
    });

    test('full cycle back to original value does not advance turn or push undo', () async {
      final controller = GeneralaController(
        match: _buildMatch(['Ana', 'Beto']),
        store: _FakeGeneralaStore(),
        debounceDuration: const Duration(milliseconds: 60),
      );
      addTearDown(controller.dispose);

      // 7 taps on a number returns to empty
      for (var i = 0; i < 7; i++) {
        controller.tapCell(0, GeneralaCategory.one);
      }
      await Future<void>.delayed(const Duration(milliseconds: 120));

      expect(controller.activePlayerIndex, 0);
      expect(controller.canUndo, isFalse);
      expect(controller.totalScore(0), 0);
    });

    test('computes totals, leaders, ties, and board completion accurately', () {
      final store = _FakeGeneralaStore();
      final controller = GeneralaController(
        match: _buildMatch(['Ana', 'Beto']),
        store: store,
        debounceDuration: const Duration(seconds: 5),
      );
      addTearDown(controller.dispose);

      for (final category in GeneralaCategory.values) {
        if (category == GeneralaCategory.generala) {
          controller.tapCell(0, category); // 50 armada (not servida)
          controller.flushPending();
          controller.tapCell(1, category); // 50 armada
          controller.flushPending();
        } else {
          controller.crossEmptyCell(0, category);
          controller.crossEmptyCell(1, category);
        }
      }

      expect(controller.isCompleted, isTrue);
      expect(controller.totalScore(0), 50);
      expect(controller.totalScore(1), 50);
      expect(controller.leaderIndices, {0, 1});
      expect(controller.pendingEndEvent?.type, GeneralaEndType.completed);
      expect(store.finishCalls, 1);

      // Undo last cell reopens the completed match cleanly
      expect(controller.undo(), isTrue);
      expect(controller.isCompleted, isFalse);
      expect(store.reopenCalls, 1);
    });

    test('load() hydrates persisted cells and infers next active player', () async {
      final store = _FakeGeneralaStore();
      store.savedCells[100] = {
        GeneralaCategory.one: const GeneralaCellValue.scored(4),
        GeneralaCategory.escalera: const GeneralaCellValue.scored(25, isServida: true),
      };
      store.savedCells[101] = {
        GeneralaCategory.one: const GeneralaCellValue.scored(3),
      };

      final controller = GeneralaController(
        match: _buildMatch(['Ana', 'Beto']),
        store: store,
      );
      addTearDown(controller.dispose);

      await controller.load();

      expect(controller.totalScore(0), 29);
      expect(controller.totalScore(1), 3);
      expect(controller.activePlayerIndex, 1); // Beto has fewer filled cells
      expect(controller.isLeader(0), isTrue);
      expect(controller.isLeader(1), isFalse);
    });

    test('dispose cancels pending timer safely without errors', () async {
      final controller = GeneralaController(
        match: _buildMatch(['Ana', 'Beto']),
        store: _FakeGeneralaStore(),
        debounceDuration: const Duration(milliseconds: 50),
      );

      controller.tapCell(0, GeneralaCategory.four);
      controller.dispose();

      await Future<void>.delayed(const Duration(milliseconds: 100));
      // Passes if no disposed ChangeNotifier exception is thrown.
    });
  });
}
