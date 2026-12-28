import 'package:anotador/controllers/game_controller.dart';
import 'package:anotador/fragments/game_list.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/game.dart';
import 'package:anotador/model/game_type.dart';
import 'package:anotador/model/generala_game.dart';
import 'package:anotador/model/home_summary.dart';
import 'package:anotador/model/match.dart';
import 'package:anotador/model/match_status.dart';
import 'package:anotador/model/team.dart';
import 'package:anotador/model/team_status.dart';
import 'package:anotador/model/truco_game.dart';
import 'package:anotador/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _StubGameController extends GameController {
  _StubGameController({
    required List<Game> games,
    Match? ongoingMatch,
    LastPlayDaySummary? lastPlayDaySummary,
  })  : _stubGames = games,
        _stubOngoing = ongoingMatch,
        _stubSummary = lastPlayDaySummary;

  final List<Game> _stubGames;
  final Match? _stubOngoing;
  final LastPlayDaySummary? _stubSummary;

  @override
  List<Game>? get games => _stubGames;

  @override
  Match? get ongoingMatch => _stubOngoing;

  @override
  LastPlayDaySummary? get lastPlayDaySummary => _stubSummary;

  @override
  Future<void> initGameList() async {}

  @override
  Future<void> refreshStats() async {}
}

Widget _buildHome({
  required GameController controller,
  Locale locale = const Locale('es'),
  ThemeData? theme,
}) {
  return ChangeNotifierProvider<GameController>.value(
    value: controller,
    child: MaterialApp(
      theme: theme ?? AppTheme.darkTheme,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: GameListScreen()),
    ),
  );
}

void main() {
  group('LastPlayDaySummary.fromMatchRecords', () {
    test('returns null for empty records', () {
      expect(LastPlayDaySummary.fromMatchRecords(const []), isNull);
    });

    test('aggregates multiple games on the same day and orders by play count',
        () {
      final day = DateTime(2026, 12, 27, 22, 30);
      final summary = LastPlayDaySummary.fromMatchRecords([
        DayMatchRecord(
          gameId: 2,
          gameName: 'Truco',
          gameTypeId: GameType.TRUCO,
          endAt: day,
          ownerStatusId: TeamStatus.WON,
        ),
        DayMatchRecord(
          gameId: 3,
          gameName: 'Generala',
          gameTypeId: GameType.GENERALA,
          endAt: day.subtract(const Duration(minutes: 20)),
          ownerStatusId: TeamStatus.WON,
        ),
        DayMatchRecord(
          gameId: 3,
          gameName: 'Generala',
          gameTypeId: GameType.GENERALA,
          endAt: day.subtract(const Duration(minutes: 45)),
          ownerStatusId: TeamStatus.LOST,
        ),
        DayMatchRecord(
          gameId: 3,
          gameName: 'Generala',
          gameTypeId: GameType.GENERALA,
          endAt: day.subtract(const Duration(hours: 1)),
          ownerStatusId: TeamStatus.WON,
        ),
      ]);

      expect(summary, isNotNull);
      expect(summary!.date, DateTime(2026, 12, 27));
      expect(summary.totalPlayed, 4);
      expect(summary.totalWon, 3);
      expect(summary.totalLost, 1);
      expect(summary.lastGameId, 2);
      expect(summary.lastGameName, 'Truco');

      expect(summary.games, hasLength(2));
      expect(summary.games.first.gameName, 'Generala');
      expect(summary.games.first.played, 3);
      expect(summary.games.first.won, 2);
      expect(summary.games.first.lost, 1);

      expect(summary.games.last.gameName, 'Truco');
      expect(summary.games.last.played, 1);
      expect(summary.games.last.won, 1);
      expect(summary.games.last.lost, 0);
    });
  });

  group('GameListScreen Step 1 Home redesign', () {
    testWidgets('shows editorial header, welcome hero, and clean game rows',
        (tester) async {
      final uno = Game(
        id: 1,
        name: 'Uno',
        targetScore: 201,
        targetScoreWins: false,
        isNegativeAllowed: false,
      );
      final truco = TrucoGame(
        id: 2,
        name: 'Truco',
        targetScore: 30,
        targetScoreWins: true,
        twoHalves: true,
      );

      final controller = _StubGameController(games: [uno, truco]);
      await tester.pumpWidget(_buildHome(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('Anotador'), findsOneWidget);
      expect(find.text('¿A qué jugamos hoy?'), findsOneWidget);
      expect(find.text('Nuevo juego'), findsOneWidget);
      expect(find.text('Uno'), findsOneWidget);
      expect(find.text('Truco'), findsOneWidget);
      // No filled tonal icon button in app bar, and no 0-0 badges on unplayed games.
      expect(find.byType(IconButton), findsNothing);
      expect(find.text('0'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'prioritizes ongoing match hero with live scores and Resume CTA',
        (tester) async {
      final truco = TrucoGame(
        id: 2,
        name: 'Truco',
        targetScore: 30,
        targetScoreWins: true,
        twoHalves: true,
      );
      final teamUs = Team(name: 'Nosotros', statusId: TeamStatus.PLAYING)
        ..scoreList = [0, 14];
      final teamThem = Team(name: 'Ellos', statusId: TeamStatus.PLAYING)
        ..scoreList = [0, 12];
      final ongoing = Match(
        id: 99,
        game: truco,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        statusId: MatchStatus.IN_PROGRES,
        isFFA: false,
        teams: [teamUs, teamThem],
      );
      final summary = LastPlayDaySummary(
        date: DateTime.now(),
        totalPlayed: 1,
        totalWon: 1,
        totalLost: 0,
        games: const [
          GameDayBreakdown(
            gameId: 3,
            gameName: 'Generala',
            gameTypeId: GameType.GENERALA,
            played: 1,
            won: 1,
            lost: 0,
          ),
        ],
        lastGameId: 3,
        lastGameName: 'Generala',
      );

      final controller = _StubGameController(
        games: [truco, GeneralaGame(id: 3, name: 'Generala')],
        ongoingMatch: ongoing,
        lastPlayDaySummary: summary,
      );

      await tester.pumpWidget(_buildHome(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('Partida en curso'), findsOneWidget);
      expect(find.text('Nosotros 14', findRichText: true), findsOneWidget);
      expect(find.text('Ellos 12', findRichText: true), findsOneWidget);
      expect(find.text('Reanudar'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      // Summary hero should not render while an ongoing match is active.
      expect(find.text('Ganaste en Generala'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'renders multi-game last play day summary (3 Generalas + 1 Truco)',
        (tester) async {
      final truco = TrucoGame(
        id: 2,
        name: 'Truco',
        targetScore: 30,
        targetScoreWins: true,
        twoHalves: true,
      )..won = 1;
      final generala = GeneralaGame(id: 3, name: 'Generala')
        ..won = 2
        ..lost = 1;
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final summary = LastPlayDaySummary(
        date: DateTime(yesterday.year, yesterday.month, yesterday.day),
        totalPlayed: 4,
        totalWon: 3,
        totalLost: 1,
        games: const [
          GameDayBreakdown(
            gameId: 3,
            gameName: 'Generala',
            gameTypeId: GameType.GENERALA,
            played: 3,
            won: 2,
            lost: 1,
          ),
          GameDayBreakdown(
            gameId: 2,
            gameName: 'Truco',
            gameTypeId: GameType.TRUCO,
            played: 1,
            won: 1,
            lost: 0,
          ),
        ],
        lastGameId: 2,
        lastGameName: 'Truco',
      );

      final controller = _StubGameController(
        games: [truco, generala],
        lastPlayDaySummary: summary,
      );

      await tester.pumpWidget(_buildHome(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('Última jornada · Ayer'), findsOneWidget);
      expect(find.text('Ganaste 3 de 4'), findsOneWidget);
      expect(find.text('Generala · 2G · 1P'), findsOneWidget);
      expect(find.text('Truco · 1G'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders formatted older date in English without overflow',
        (tester) async {
      final generala = GeneralaGame(id: 3, name: 'Generala')..won = 1;
      final olderDate = DateTime.now().subtract(const Duration(days: 5));
      final summary = LastPlayDaySummary(
        date: DateTime(olderDate.year, olderDate.month, olderDate.day),
        totalPlayed: 1,
        totalWon: 1,
        totalLost: 0,
        games: const [
          GameDayBreakdown(
            gameId: 3,
            gameName: 'Generala',
            gameTypeId: GameType.GENERALA,
            played: 1,
            won: 1,
            lost: 0,
          ),
        ],
        lastGameId: 3,
        lastGameName: 'Generala',
      );

      final controller = _StubGameController(
        games: [generala],
        lastPlayDaySummary: summary,
      );

      await tester.pumpWidget(
        _buildHome(
          controller: controller,
          locale: const Locale('en'),
          theme: AppTheme.lightTheme,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Scoreboard'), findsOneWidget);
      expect(find.text('You won at Generala'), findsOneWidget);
      expect(find.text('Rematch'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
