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
import 'package:lucide_icons_flutter/lucide_icons.dart';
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
  VoidCallback? onOpenHistory,
  double textScale = 1.0,
}) {
  return ChangeNotifierProvider<GameController>.value(
    value: controller,
    child: MaterialApp(
      theme: theme ?? AppTheme.darkTheme,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: Scaffold(
        body: GameListScreen(onOpenHistory: onOpenHistory),
      ),
    ),
  );
}

LastPlayDaySummary _makeSummary({
  required int won,
  required int lost,
  int? lastMatchId,
  DateTime? date,
}) {
  final day = date ?? DateTime(2026, 12, 27);
  return LastPlayDaySummary(
    date: day,
    totalPlayed: won + lost,
    totalWon: won,
    totalLost: lost,
    games: [
      GameDayBreakdown(
        gameId: 2,
        gameName: 'Truco',
        gameTypeId: GameType.TRUCO,
        played: won + lost,
        won: won,
        lost: lost,
      ),
    ],
    lastGameId: 2,
    lastGameName: 'Truco',
    lastMatchId: lastMatchId,
  );
}

void main() {
  group('LastPlayDaySummary.fromMatchRecords', () {
    test('returns null for empty records', () {
      expect(LastPlayDaySummary.fromMatchRecords(const []), isNull);
    });

    test('aggregates multiple games, stores lastMatchId, and sets seed', () {
      final day = DateTime(2026, 12, 27, 22, 30);
      final summary = LastPlayDaySummary.fromMatchRecords([
        DayMatchRecord(
          matchId: 42,
          gameId: 2,
          gameName: 'Truco',
          gameTypeId: GameType.TRUCO,
          endAt: day,
          ownerStatusId: TeamStatus.WON,
        ),
        DayMatchRecord(
          matchId: 41,
          gameId: 3,
          gameName: 'Generala',
          gameTypeId: GameType.GENERALA,
          endAt: day.subtract(const Duration(minutes: 20)),
          ownerStatusId: TeamStatus.WON,
        ),
        DayMatchRecord(
          matchId: 40,
          gameId: 3,
          gameName: 'Generala',
          gameTypeId: GameType.GENERALA,
          endAt: day.subtract(const Duration(minutes: 45)),
          ownerStatusId: TeamStatus.LOST,
        ),
        DayMatchRecord(
          matchId: 39,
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
      expect(summary.lastMatchId, 42);
      expect(summary.sessionSeed, 42);

      expect(summary.games, hasLength(2));
      expect(summary.games.first.gameName, 'Generala');
      expect(summary.games.last.gameName, 'Truco');
    });

    test('falls back to YYYYMMDD date seed when lastMatchId is null', () {
      final summary = _makeSummary(
        won: 2,
        lost: 1,
        date: DateTime(2026, 12, 27),
      );
      expect(summary.sessionSeed, 20261227);
    });
  });

  group('resolveLastSessionPhrase', () {
    test('returns exact deterministic phrases in Spanish for all buckets',
        () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('es'));

      // Undefeated (3 phrases)
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 3, lost: 0, lastMatchId: 0), l10n),
        'Barrida total (3 de 3). A otra cosa.',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 3, lost: 0, lastMatchId: 1), l10n),
        'Invicto. ¿Alguien que haga frente?',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 3, lost: 0, lastMatchId: 2), l10n),
        'No dejaste ni las migas.',
      );

      // Majority win (3 phrases)
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 3, lost: 1, lastMatchId: 0), l10n),
        'Afuera las excusas: 3 de 4 adentro.',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 3, lost: 1, lastMatchId: 1), l10n),
        'Buena cosecha (3 de 4). Se picó.',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 3, lost: 1, lastMatchId: 2), l10n),
        'Salió redonda la jornada.',
      );

      // Even (3 phrases)
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 2, lost: 2, lastMatchId: 0), l10n),
        'Palo y palo (2 de 4). Falta el desempate.',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 2, lost: 2, lastMatchId: 1), l10n),
        'Ni para vos ni para mí. ¿Revancha?',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 2, lost: 2, lastMatchId: 2), l10n),
        'Tablas. Esto no puede quedar así.',
      );

      // Majority loss (3 phrases)
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 1, lost: 2, lastMatchId: 0), l10n),
        'Dura la mano (1 de 3). ¿Revancha?',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 1, lost: 2, lastMatchId: 1), l10n),
        'Al menos zafaste del zapatero.',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 1, lost: 2, lastMatchId: 2), l10n),
        'Jornada cuesta arriba. A levantar.',
      );

      // Winless (3 phrases)
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 0, lost: 3, lastMatchId: 0), l10n),
        'De esta sesión no se habla.',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 0, lost: 3, lastMatchId: 1), l10n),
        'Cero de 3. La próxima sale, tranquilo.',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 0, lost: 3, lastMatchId: 2), l10n),
        'Hoy tocó pagar el asado.',
      );

      // Single win (2 phrases)
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 1, lost: 0, lastMatchId: 0), l10n),
        'Una y adentro. Eficacia pura.',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 1, lost: 0, lastMatchId: 1), l10n),
        'Cortita y al pie: victoria.',
      );

      // Single loss (2 phrases)
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 0, lost: 1, lastMatchId: 0), l10n),
        'Esa fue de calentamiento, ¿no?',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 0, lost: 1, lastMatchId: 1), l10n),
        'Una sola no cuenta. Revancha.',
      );
    });

    test('returns exact deterministic phrases in English for all buckets',
        () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));

      expect(
        resolveLastSessionPhrase(_makeSummary(won: 3, lost: 0, lastMatchId: 0), l10n),
        'Undefeated (3/3). Anyone else?',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 3, lost: 1, lastMatchId: 0), l10n),
        'Solid run — won 3 of 4.',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 2, lost: 2, lastMatchId: 0), l10n),
        'Neck and neck (2/4). Tiebreaker?',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 1, lost: 2, lastMatchId: 0), l10n),
        'Rough one (1/3). Rematch?',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 0, lost: 3, lastMatchId: 1), l10n),
        '0 for 3. Nowhere to go but up.',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 1, lost: 0, lastMatchId: 0), l10n),
        'One and done. Clean win.',
      );
      expect(
        resolveLastSessionPhrase(_makeSummary(won: 0, lost: 1, lastMatchId: 1), l10n),
        "Doesn't count. Run it back.",
      );
    });

    test('is deterministic for the same session seed', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      final s1 = _makeSummary(won: 3, lost: 1, lastMatchId: 77);
      final s2 = _makeSummary(won: 3, lost: 1, lastMatchId: 77);
      expect(
        resolveLastSessionPhrase(s1, l10n),
        resolveLastSessionPhrase(s2, l10n),
      );
    });
  });

  group('GameListScreen visual hierarchy refactor', () {
    testWidgets(
        'hides top banner when no history, keeps clean GAMES header, and puts custom game card at end',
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
      await tester.pumpWidget(
        _buildHome(controller: controller, locale: const Locale('en')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Scoreboard'), findsOneWidget);
      expect(find.text('GAMES'), findsOneWidget);
      // Welcome hero removed; no top banner when history is empty.
      expect(find.text('Ready to keep score?'), findsNothing);
      // "+ New game" removed from header.
      expect(find.text('New game'), findsNothing);
      // Dashed card moved to end of games list.
      expect(find.text('Create custom game'), findsOneWidget);
      expect(find.text('Set your own rules & target score'), findsOneWidget);
      expect(find.byIcon(LucideIcons.plus), findsOneWidget);

      final gamesHeaderY = tester.getTopLeft(find.text('GAMES')).dy;
      final trucoY = tester.getTopLeft(find.text('Truco')).dy;
      final createCustomY =
          tester.getTopLeft(find.text('Create custom game')).dy;
      expect(gamesHeaderY, lessThan(trucoY));
      expect(trucoY, lessThan(createCustomY));

      // Neutral monochrome styling: no FilledButton or IconButton on home.
      expect(find.byType(FilledButton), findsNothing);
      expect(find.byType(IconButton), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'renders floating mini-player above bottom and passive last session banner together without Live tag on game card',
        (tester) async {
      final truco = TrucoGame(
        id: 2,
        name: 'Truco',
        targetScore: 30,
        targetScoreWins: true,
        twoHalves: true,
      );
      final teamUs = Team(name: 'Us', statusId: TeamStatus.PLAYING)
        ..scoreList = [0, 3];
      final teamThem = Team(name: 'Them', statusId: TeamStatus.PLAYING)
        ..scoreList = [0, 0];
      final ongoing = Match(
        id: 99,
        game: truco,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        statusId: MatchStatus.IN_PROGRES,
        isFFA: false,
        teams: [teamUs, teamThem],
      );

      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final summary = _makeSummary(
        won: 3,
        lost: 1,
        lastMatchId: 0,
        date: DateTime(yesterday.year, yesterday.month, yesterday.day),
      );

      var historyOpened = false;
      final controller = _StubGameController(
        games: [truco, GeneralaGame(id: 3, name: 'Generala')],
        ongoingMatch: ongoing,
        lastPlayDaySummary: summary,
      );

      await tester.pumpWidget(
        _buildHome(
          controller: controller,
          locale: const Locale('en'),
          onOpenHistory: () => historyOpened = true,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Top "Match in progress" card is gone.
      expect(find.text('Match in progress'), findsNothing);

      // Compact passive "Last session" banner appears at top without breakdown chips.
      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.text('Solid run — won 3 of 4.'), findsOneWidget);
      expect(find.textContaining('3W'), findsNothing);

      // Tapping last session banner navigates to History tab.
      await tester.tap(find.text('Solid run — won 3 of 4.'));
      await tester.pump();
      expect(historyOpened, isTrue);

      // Floating mini-player renders at the bottom with score & Resume pill.
      expect(
        find.text('Truco · Us 3 – 0', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Resume'), findsOneWidget);

      final bannerY =
          tester.getTopLeft(find.text('Solid run — won 3 of 4.')).dy;
      final gamesY = tester.getTopLeft(find.text('GAMES')).dy;
      final resumeY = tester.getTopLeft(find.text('Resume')).dy;
      expect(bannerY, lessThan(gamesY));
      expect(gamesY, lessThan(resumeY));

      // No duplicate Live indicator on game row.
      expect(find.text('Live'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'handles 320px narrow screen and 200% text scale with mini-player without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final truco = TrucoGame(
        id: 2,
        name: 'Truco',
        targetScore: 30,
        targetScoreWins: true,
        twoHalves: true,
      )..won = 4;
      final teamUs = Team(name: 'Nosotros', statusId: TeamStatus.PLAYING)
        ..scoreList = [0, 14];
      final teamThem = Team(name: 'Ellos', statusId: TeamStatus.PLAYING)
        ..scoreList = [0, 12];
      final ongoing = Match(
        id: 7,
        game: truco,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        statusId: MatchStatus.IN_PROGRES,
        isFFA: false,
        teams: [teamUs, teamThem],
      );
      final summary = _makeSummary(
        won: 2,
        lost: 2,
        lastMatchId: 12,
        date: DateTime.now(),
      );

      final controller = _StubGameController(
        games: [truco, GeneralaGame(id: 3, name: 'Generala')],
        ongoingMatch: ongoing,
        lastPlayDaySummary: summary,
      );

      await tester.pumpWidget(
        _buildHome(
          controller: controller,
          locale: const Locale('es'),
          theme: AppTheme.lightTheme,
          textScale: 2.0,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Anotador'), findsOneWidget);
      expect(find.text('Hoy'), findsOneWidget);
      expect(find.text('Reanudar'), findsOneWidget);
      expect(find.text('En vivo'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
