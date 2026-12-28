import 'package:anotador/model/generala/generala_models.dart';
import 'package:anotador/model/match_status.dart';
import 'package:anotador/model/team.dart';
import 'package:anotador/model/team_status.dart';
import 'package:anotador/repositories/tables.dart';
import 'package:anotador/utils/app_data.dart';
import 'package:anotador/utils/date_helper.dart';
import 'package:sqflite/sqflite.dart';

/// Abstraction for Generala persistence so controllers remain 100% unit-testable.
abstract class GeneralaStore {
  Future<Map<int, Map<GeneralaCategory, GeneralaCellValue>>> loadMatchCells(
    int matchId,
  );

  Future<void> saveCell({
    required int matchId,
    required int teamId,
    required GeneralaCategory category,
    required GeneralaCellValue value,
    required int teamTotal,
  });

  Future<void> markMatchInProgress(int matchId);

  Future<void> finishMatch({
    required int matchId,
    required List<Team> teams,
    required List<int> totals,
    required Set<int> winnerIndices,
  });

  Future<void> reopenMatch({
    required int matchId,
    required List<Team> teams,
  });

  Future<void> clearMatchCells(int matchId);
}

class GeneralaRepository implements GeneralaStore {
  const GeneralaRepository();

  @override
  Future<Map<int, Map<GeneralaCategory, GeneralaCellValue>>> loadMatchCells(
    int matchId,
  ) async {
    final db = await AppData.database;
    final rows = await db.query(
      Tables.generala_entry,
      where: '${Tables.generala_entry}_match_id = ?',
      whereArgs: [matchId],
    );

    final result = <int, Map<GeneralaCategory, GeneralaCellValue>>{};
    for (final row in rows) {
      final teamId = row['${Tables.generala_entry}_team_id'] as int;
      final categoryKey = row['${Tables.generala_entry}_category'] as String;
      final category = GeneralaCategory.fromStorageKey(categoryKey);
      if (category == null) continue;

      final value = row['${Tables.generala_entry}_value'] as int;
      final isServida =
          ((row['${Tables.generala_entry}_is_servida'] as int?) ?? 0) > 0;

      result.putIfAbsent(teamId, () => {})[category] =
          GeneralaCellValue.fromDb(
        value: value,
        isServida: isServida,
      );
    }
    return result;
  }

  @override
  Future<void> saveCell({
    required int matchId,
    required int teamId,
    required GeneralaCategory category,
    required GeneralaCellValue value,
    required int teamTotal,
  }) async {
    final db = await AppData.database;
    final now = DateUtils.instance.toDB(DateTime.now());

    await db.transaction((txn) async {
      if (value.isEmpty) {
        await txn.delete(
          Tables.generala_entry,
          where:
              '${Tables.generala_entry}_match_id = ? AND ${Tables.generala_entry}_team_id = ? AND ${Tables.generala_entry}_category = ?',
          whereArgs: [matchId, teamId, category.storageKey],
        );
      } else {
        await txn.insert(
          Tables.generala_entry,
          {
            '${Tables.generala_entry}_match_id': matchId,
            '${Tables.generala_entry}_team_id': teamId,
            '${Tables.generala_entry}_category': category.storageKey,
            '${Tables.generala_entry}_value': value.dbValue,
            '${Tables.generala_entry}_is_servida': value.isServida ? 1 : 0,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      // Keep team_score synced with the player's latest total for stats/history.
      await txn.delete(
        Tables.team_score,
        where: '${Tables.team_score}_team_id = ?',
        whereArgs: [teamId],
      );
      await txn.insert(Tables.team_score, {
        '${Tables.team_score}_team_id': teamId,
        '${Tables.team_score}_score': teamTotal,
        '${Tables.team_score}_created_at': now,
      });

      await txn.update(
        Tables.match,
        {'${Tables.match}_updated_at': now},
        where: '${Tables.match}_id = ?',
        whereArgs: [matchId],
      );
    });
  }

  @override
  Future<void> markMatchInProgress(int matchId) async {
    final db = await AppData.database;
    final now = DateUtils.instance.toDB(DateTime.now());
    await db.update(
      Tables.match,
      {
        '${Tables.match}_status_id': MatchStatus.IN_PROGRES,
        '${Tables.match}_updated_at': now,
      },
      where: '${Tables.match}_id = ?',
      whereArgs: [matchId],
    );
  }

  @override
  Future<void> finishMatch({
    required int matchId,
    required List<Team> teams,
    required List<int> totals,
    required Set<int> winnerIndices,
  }) async {
    final db = await AppData.database;
    final now = DateUtils.instance.toDB(DateTime.now());

    await db.transaction((txn) async {
      for (var i = 0; i < teams.length; i++) {
        final teamId = teams[i].id;
        if (teamId == null) continue;
        final statusId =
            winnerIndices.contains(i) ? TeamStatus.WON : TeamStatus.LOST;

        await txn.update(
          Tables.team,
          {'${Tables.team}_status_id': statusId},
          where: '${Tables.team}_id = ?',
          whereArgs: [teamId],
        );
        await txn.delete(
          Tables.team_score,
          where: '${Tables.team_score}_team_id = ?',
          whereArgs: [teamId],
        );
        await txn.insert(Tables.team_score, {
          '${Tables.team_score}_team_id': teamId,
          '${Tables.team_score}_score': totals[i],
          '${Tables.team_score}_created_at': now,
        });
      }

      await txn.update(
        Tables.match,
        {
          '${Tables.match}_status_id': MatchStatus.ENDED,
          '${Tables.match}_end_at': now,
          '${Tables.match}_updated_at': now,
        },
        where: '${Tables.match}_id = ?',
        whereArgs: [matchId],
      );
    });
  }

  @override
  Future<void> reopenMatch({
    required int matchId,
    required List<Team> teams,
  }) async {
    final db = await AppData.database;
    final now = DateUtils.instance.toDB(DateTime.now());

    await db.transaction((txn) async {
      for (final team in teams) {
        final teamId = team.id;
        if (teamId == null) continue;
        await txn.update(
          Tables.team,
          {'${Tables.team}_status_id': TeamStatus.PLAYING},
          where: '${Tables.team}_id = ?',
          whereArgs: [teamId],
        );
      }

      await txn.update(
        Tables.match,
        {
          '${Tables.match}_status_id': MatchStatus.IN_PROGRES,
          '${Tables.match}_end_at': null,
          '${Tables.match}_updated_at': now,
        },
        where: '${Tables.match}_id = ?',
        whereArgs: [matchId],
      );
    });
  }

  @override
  Future<void> clearMatchCells(int matchId) async {
    final db = await AppData.database;
    await db.delete(
      Tables.generala_entry,
      where: '${Tables.generala_entry}_match_id = ?',
      whereArgs: [matchId],
    );
  }
}
