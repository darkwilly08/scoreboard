import 'package:anotador/controllers/game_controller.dart';
import 'package:anotador/model/game.dart';
import 'package:anotador/model/match.dart';
import 'package:anotador/model/match_status.dart';
import 'package:anotador/model/team.dart';
import 'package:anotador/model/team_status.dart';
import 'package:anotador/repositories/match_repository.dart';
import 'package:flutter/material.dart';

class MatchUndoSnapshot {
  const MatchUndoSnapshot({
    required this.team,
    required this.scoreLengthAfter,
    required this.teamStatusBefore,
    required this.matchStatusBefore,
    required this.endAtBefore,
    required this.allTeamStatusesBefore,
  });

  final Team team;
  final int scoreLengthAfter;
  final int teamStatusBefore;
  final int matchStatusBefore;
  final DateTime? endAtBefore;
  final Map<Team, int> allTeamStatusesBefore;
}

class MatchController extends ChangeNotifier {
  GameController? _gameController;
  final MatchRepository _matchRepository = MatchRepository();
  Match? _match;
  Future<void> _dbQueue = Future<void>.value();

  Future<void> _enqueueDb(Future<void> Function() task) {
    final next = _dbQueue.then((_) => task()).catchError((Object _) {
      // Keep the persistence queue alive even if a single DB call fails.
    });
    _dbQueue = next;
    return next;
  }

  Match? get match => _match;

  MatchController();

  MatchController update(GameController? gameController) {
    _gameController = gameController;
    return this;
  }

  Future<void> start(Game game, bool isFFA, List<Team> teams) async {
    _match = Match(
        game: game,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        statusId: MatchStatus.CREATED,
        isFFA: isFFA,
        teams: teams);

    await _matchRepository.insert(_match!);
    notifyListeners();
  }

  Future<Match?> getMatchInProgressByGameId(int gameId) async {
    return _matchRepository.getMatchByStatusAndGameId(
        MatchStatus.IN_PROGRES, gameId);
  }

  void continueMatch(Match match) {
    _match = match;
    notifyListeners();
  }

  Future<void> restartMatch() async {
    await cancelMatchesByGameId(
        _match!.game.id!); //to be sure there is no match in progress
    // regenerate teams
    List<Team> newTeams =
        _match!.teams!.map((team) => Team.createCopy(team)).toList();
    await start(_match!.game, _match!.isFFA, newTeams);
  }

  Future<void> addTeam(Team team) async {
    if (_match == null) {
      throw Exception("match is not initilized");
    }
    team.match = _match;
    _match!.teams!.add(team);
    await _matchRepository.addTeam(team);
    notifyListeners();
  }

  Future<void> cancelMatchesByGameId(int gameId) async {
    await _matchRepository.cancelMatchesByGameId(gameId);
    await _gameController?.refreshStats();
  }

  Future<void> removeLatestResult(Team team) async {
    final wasRemoved = team.removeLastSync();
    if (!wasRemoved) return;

    final teamId = team.id;
    final statusId = team.status.id;
    await _enqueueDb(() async {
      if (teamId != null) {
        await _matchRepository.removeLastScore(team);
        await _matchRepository.updateTeamStatus(teamId, statusId);
      }
    });
  }

  /// Reverts a committed score entry captured with [snapshot], including
  /// reopening the match and restoring team statuses if that commit ended it.
  Future<bool> undoCommit(MatchUndoSnapshot snapshot) async {
    final match = _match;
    final team = snapshot.team;
    if (match == null || team.scoreList.length != snapshot.scoreLengthAfter) {
      return false;
    }

    final bool wasEndedByCommit =
        snapshot.matchStatusBefore != MatchStatus.ENDED &&
            match.status.id == MatchStatus.ENDED;

    final bool wasRemoved = await team.removeLast();
    if (!wasRemoved) return false;

    if (team.id != null) {
      await _matchRepository.removeLastScore(team);
    }

    if (wasEndedByCommit) {
      match.status.id = snapshot.matchStatusBefore;
      match.endAt = snapshot.endAtBefore;
      for (final entry in snapshot.allTeamStatusesBefore.entries) {
        entry.key.status.id = entry.value;
        if (entry.key.id != null) {
          await _matchRepository.updateTeamStatus(entry.key.id!, entry.value);
        }
      }
      await _matchRepository.update(match);
      await _gameController?.refreshStats();
    } else {
      team.status.id = snapshot.teamStatusBefore;
      if (team.id != null) {
        await _matchRepository.updateTeamStatus(team.id!, team.status.id);
      }
    }

    notifyListeners();
    return true;
  }

  /// Captures match & team state before calling [addResult] so an undo action
  /// can restore the exact pre-commit state.
  MatchUndoSnapshot captureUndoSnapshot(Team team) {
    final teams = _match?.teams ?? const <Team>[];
    return MatchUndoSnapshot(
      team: team,
      scoreLengthAfter: team.scoreList.length + 1,
      teamStatusBefore: team.status.id,
      matchStatusBefore: _match?.status.id ?? MatchStatus.IN_PROGRES,
      endAtBefore: _match?.endAt,
      allTeamStatusesBefore: {
        for (final t in teams) t: t.status.id,
      },
    );
  }

  /* TODO: Review this method. I think this should be responsibility of Match
        Maybe something like isOnePlayerStanding() */
  bool hasOthersLost() {
    // all lost except you
    return (_match!.teams!.length -
            _match!.teams!
                .where((p) => p.status.id == TeamStatus.LOST)
                .length) ==
        1;
  }

  Future<void> addResult(Team team, int value) async {
    final match = _match;
    if (match == null) return;

    final wasAdded = team.addResultSync(value);
    final int? scoreToPersist = wasAdded ? team.scoreList.last : null;
    final bool matchEnded = team.status.id == TeamStatus.WON || hasOthersLost();
    final now = DateTime.now();
    match.updatedAt = now;

    if (matchEnded) {
      match.status.id = MatchStatus.ENDED;
      match.endAt = now;
      notifyListeners();
      await _enqueueDb(() async {
        if (scoreToPersist != null) {
          await _matchRepository.addScore(team, scoreToPersist);
        }
        await _matchRepository.setTeamStatusByMatch(match);
        await _matchRepository.update(match);
        await _gameController?.refreshStats();
      });
    } else {
      match.status.id = MatchStatus.IN_PROGRES;
      await _enqueueDb(() async {
        if (scoreToPersist != null) {
          await _matchRepository.addScore(team, scoreToPersist);
        }
        await _matchRepository.update(match);
      });
    }
  }
}
