import 'package:anotador/model/team_status.dart';

/// Raw ended-match row belonging to the most recent day with finished matches.
class DayMatchRecord {
  const DayMatchRecord({
    this.matchId,
    required this.gameId,
    required this.gameName,
    required this.gameTypeId,
    required this.endAt,
    this.ownerStatusId,
  });

  final int? matchId;
  final int gameId;
  final String gameName;
  final int gameTypeId;
  final DateTime endAt;

  /// [TeamStatus.WON], [TeamStatus.LOST], or `null` when the owner did not play.
  final int? ownerStatusId;
}

/// Aggregated result for a single game within the last played day.
class GameDayBreakdown {
  const GameDayBreakdown({
    required this.gameId,
    required this.gameName,
    required this.gameTypeId,
    required this.played,
    required this.won,
    required this.lost,
  });

  final int gameId;
  final String gameName;
  final int gameTypeId;
  final int played;
  final int won;
  final int lost;

  int get ownerMatches => won + lost;
}

/// Summary of all finished matches from the most recent calendar day played.
class LastPlayDaySummary {
  const LastPlayDaySummary({
    required this.date,
    required this.totalPlayed,
    required this.totalWon,
    required this.totalLost,
    required this.games,
    required this.lastGameId,
    required this.lastGameName,
    this.lastMatchId,
  });

  final DateTime date;
  final int totalPlayed;
  final int totalWon;
  final int totalLost;
  final List<GameDayBreakdown> games;
  final int lastGameId;
  final String lastGameName;
  final int? lastMatchId;

  int get ownerMatches => totalWon + totalLost;

  /// Deterministic seed based on the latest match ID (falling back to date)
  /// so dynamic copy stays stable across tab switches.
  int get sessionSeed {
    final seed = lastMatchId ?? (date.year * 10000 + date.month * 100 + date.day);
    return seed.abs();
  }

  /// Builds a [LastPlayDaySummary] from [records] sorted newest-first.
  static LastPlayDaySummary? fromMatchRecords(List<DayMatchRecord> records) {
    if (records.isEmpty) return null;

    final latest = records.first;
    final day = DateTime(
      latest.endAt.year,
      latest.endAt.month,
      latest.endAt.day,
    );

    int totalWon = 0;
    int totalLost = 0;

    final Map<int, _GameAccumulator> byGame = {};
    for (int i = 0; i < records.length; i++) {
      final record = records[i];
      final won = record.ownerStatusId == TeamStatus.WON ? 1 : 0;
      final lost = record.ownerStatusId == TeamStatus.LOST ? 1 : 0;
      totalWon += won;
      totalLost += lost;

      final acc = byGame.putIfAbsent(
        record.gameId,
        () => _GameAccumulator(
          gameId: record.gameId,
          gameName: record.gameName,
          gameTypeId: record.gameTypeId,
          firstIndex: i,
        ),
      );
      acc.played += 1;
      acc.won += won;
      acc.lost += lost;
    }

    final sorted = byGame.values.toList()
      ..sort((a, b) {
        final playedDiff = b.played.compareTo(a.played);
        if (playedDiff != 0) return playedDiff;
        return a.firstIndex.compareTo(b.firstIndex);
      });

    return LastPlayDaySummary(
      date: day,
      totalPlayed: records.length,
      totalWon: totalWon,
      totalLost: totalLost,
      games: sorted.map((acc) => acc.toBreakdown()).toList(growable: false),
      lastGameId: latest.gameId,
      lastGameName: latest.gameName,
      lastMatchId: latest.matchId,
    );
  }
}

class _GameAccumulator {
  _GameAccumulator({
    required this.gameId,
    required this.gameName,
    required this.gameTypeId,
    required this.firstIndex,
  });

  final int gameId;
  final String gameName;
  final int gameTypeId;
  final int firstIndex;
  int played = 0;
  int won = 0;
  int lost = 0;

  GameDayBreakdown toBreakdown() => GameDayBreakdown(
        gameId: gameId,
        gameName: gameName,
        gameTypeId: gameTypeId,
        played: played,
        won: won,
        lost: lost,
      );
}
