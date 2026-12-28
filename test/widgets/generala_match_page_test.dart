import 'package:anotador/controllers/game_controller.dart';
import 'package:anotador/controllers/generala_controller.dart';
import 'package:anotador/controllers/match_controller.dart';
import 'package:anotador/fragments/game_list.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/game.dart';
import 'package:anotador/model/generala/generala_models.dart';
import 'package:anotador/model/generala_game.dart';
import 'package:anotador/model/match.dart';
import 'package:anotador/model/match_status.dart';
import 'package:anotador/model/team.dart';
import 'package:anotador/model/user.dart';
import 'package:anotador/pages/game_settings.dart';
import 'package:anotador/pages/match_types/game_match_page.dart';
import 'package:anotador/pages/match_types/generala_match_page.dart';
import 'package:anotador/repositories/generala_repository.dart';
import 'package:anotador/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

class _InMemoryStore implements GeneralaStore {
  @override
  Future<void> clearMatchCells(int matchId) async {}

  @override
  Future<void> finishMatch({
    required int matchId,
    required List<Team> teams,
    required List<int> totals,
    required Set<int> winnerIndices,
  }) async {}

  @override
  Future<Map<int, Map<GeneralaCategory, GeneralaCellValue>>> loadMatchCells(
    int matchId,
  ) async =>
      {};

  @override
  Future<void> markMatchInProgress(int matchId) async {}

  @override
  Future<void> reopenMatch({
    required int matchId,
    required List<Team> teams,
  }) async {}

  @override
  Future<void> saveCell({
    required int matchId,
    required int teamId,
    required GeneralaCategory category,
    required GeneralaCellValue value,
    required int teamTotal,
  }) async {}
}

class _FakeMatchController extends MatchController {
  _FakeMatchController(this._current);
  final Match? _current;

  @override
  Match? get match => _current;
}

class _FakeGameController extends GameController {
  _FakeGameController(this._items);
  final List<Game> _items;

  @override
  List<Game>? get games => _items;

  @override
  Future<void> initGameList() async {}

  @override
  Future<void> refreshStats() async {}
}

Match _makeMatch(List<String> names) {
  final users = [
    for (var i = 0; i < names.length; i++)
      User(id: i, name: names[i], initial: names[i][0], favorite: false),
  ];
  final teams = Team.createTeam(users, oneTeamPerUser: true);
  for (var i = 0; i < teams.length; i++) {
    teams[i].id = 10 + i;
  }
  return Match(
    id: 1,
    game: GeneralaGame(id: 3, name: 'Generala'),
    createdAt: DateTime(2026, 12, 27),
    updatedAt: DateTime(2026, 12, 27),
    statusId: MatchStatus.CREATED,
    isFFA: true,
    teams: teams,
  );
}

Widget _wrapBoard({
  required GeneralaController controller,
  ThemeData? theme,
  Locale locale = const Locale('es'),
  double textScale = 1.0,
  bool? denseGrid,
}) {
  return ChangeNotifierProvider<GeneralaController>.value(
    value: controller,
    child: MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: Scaffold(body: GeneralaBoardView(denseGrid: denseGrid)),
    ),
  );
}

void main() {
  group('Generala scoreboard widget tests', () {
    testWidgets('renders 2 players and all 11 categories cleanly', (tester) async {
      final controller = GeneralaController(
        match: _makeMatch(['Ana', 'Beto']),
        store: _InMemoryStore(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(_wrapBoard(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Beto'), findsOneWidget);
      // Major categories show single-letter monogram badges without rule hints
      expect(find.text('E'), findsOneWidget);
      expect(find.text('F'), findsOneWidget);
      expect(find.text('P'), findsOneWidget);
      expect(find.text('G'), findsOneWidget);
      expect(find.text('D'), findsOneWidget);
      expect(find.text('20·25'), findsNothing);
      expect(find.bySemanticsLabel('Escalera'), findsOneWidget);
      expect(find.bySemanticsLabel('Full'), findsOneWidget);
      expect(find.bySemanticsLabel('Poker'), findsOneWidget);
      expect(find.bySemanticsLabel('Generala'), findsOneWidget);
      expect(find.bySemanticsLabel('Doble'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tap cycles cell score and long-press crosses out empty cell',
        (tester) async {
      final controller = GeneralaController(
        match: _makeMatch(['Ana', 'Beto']),
        store: _InMemoryStore(),
        debounceDuration: const Duration(seconds: 5),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(_wrapBoard(controller: controller));
      await tester.pumpAndSettle();

      final fullCells = find.bySemanticsLabel(RegExp(r'^full:'));
      expect(fullCells, findsNWidgets(2));

      // Tap Ana's Full cell twice -> 30 -> 35 (servida)
      await tester.tap(fullCells.first);
      await tester.pump(const Duration(milliseconds: 160));
      expect(controller.cellValue(0, GeneralaCategory.full).score, 30);

      await tester.tap(fullCells.first);
      await tester.pump(const Duration(milliseconds: 160));
      expect(controller.cellValue(0, GeneralaCategory.full).score, 35);
      expect(controller.cellValue(0, GeneralaCategory.full).isServida, isTrue);
      expect(controller.totalScore(0), 35);

      // Long-press Beto's Poker cell -> crossed immediately
      final pokerCells = find.bySemanticsLabel(RegExp(r'^poker:'));
      await tester.longPress(pokerCells.at(1));
      await tester.pump(const Duration(milliseconds: 160));
      expect(controller.cellValue(1, GeneralaCategory.poker).isCrossed, isTrue);
      expect(find.byIcon(LucideIcons.x), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('3 rapid taps on Generala do not trigger victory sheet; 2 taps confirmed do',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final match = _makeMatch(['Willy', 'Sofi']);
      final matchController = _FakeMatchController(match);
      final gameController = _FakeGameController([match.game]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<MatchController>.value(
              value: matchController,
            ),
            ChangeNotifierProvider<GameController>.value(value: gameController),
            Provider<GeneralaStore>.value(value: _InMemoryStore()),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: GeneralaMatchScreen(
              match: match,
              store: _InMemoryStore(),
              enableWakelock: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final generalaCell = find.bySemanticsLabel(RegExp(r'^generala:')).first;

      // 3 rapid taps -> crossed out, NO victory sheet
      await tester.tap(generalaCell);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(generalaCell);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(generalaCell);
      await tester.pump(const Duration(milliseconds: 1500));

      expect(find.text('¡Generala Servida!'), findsNothing);

      // Now test Sofi (active player 1): 2 taps -> 50 -> 55 Servida -> wait debounce
      final sofiGeneralaCell = find.bySemanticsLabel(RegExp(r'^generala:')).at(1);
      await tester.tap(sofiGeneralaCell);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(sofiGeneralaCell);
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpAndSettle();

      expect(find.text('¡Generala Servida!'), findsOneWidget);
      expect(find.text('Nueva partida'), findsOneWidget);
      expect(find.text('Seguir jugando'), findsOneWidget);

      await tester.tap(find.text('Seguir jugando'));
      await tester.pumpAndSettle();
      expect(find.text('¡Generala Servida!'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'renders 6 players with long names in dark & light mode at 320px and 200% text scale',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final names = [
        'Maximiliano Fernández',
        'Constanza López',
        'Federico',
        'Valentina',
        'Joaquín',
        'Agustina',
      ];

      for (final theme in [AppTheme.darkTheme, AppTheme.lightTheme]) {
        final controller = GeneralaController(
          match: _makeMatch(names),
          store: _InMemoryStore(),
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrapBoard(
            controller: controller,
            theme: theme,
            textScale: 2.0,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('horizontal scroll syncs header and score grid with 6 players',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = GeneralaController(
        match: _makeMatch(['P1', 'P2', 'P3', 'P4', 'P5', 'P6']),
        store: _InMemoryStore(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(_wrapBoard(controller: controller));
      await tester.pumpAndSettle();

      final scrollViews = find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      );
      expect(scrollViews, findsNWidgets(2));

      // Drag the score body horizontally left to reveal P6
      await tester.drag(scrollViews.at(1), const Offset(-400, 0));
      await tester.pumpAndSettle();

      final headerPos = tester
          .widget<SingleChildScrollView>(scrollViews.first)
          .controller!
          .offset;
      final bodyPos = tester
          .widget<SingleChildScrollView>(scrollViews.at(1))
          .controller!
          .offset;

      // With the tighter layout, almost 5 of 6 players fit at once so max scroll is ~92px.
      expect(bodyPos, greaterThan(50));
      expect((headerPos - bodyPos).abs(), lessThan(0.5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('GameMatchScreen delegates GeneralaGame to GeneralaMatchScreen',
        (tester) async {
      final match = _makeMatch(['Ana', 'Beto']);
      final matchController = _FakeMatchController(match);
      final gameController = _FakeGameController([match.game]);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<MatchController>.value(
              value: matchController,
            ),
            ChangeNotifierProvider<GameController>.value(value: gameController),
            Provider<GeneralaStore>.value(value: _InMemoryStore()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const GameMatchScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GeneralaMatchScreen), findsOneWidget);
      expect(find.text('Generala'), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('GameListScreen shows Generala with its rule summary',
        (tester) async {
      final gameController = _FakeGameController([
        GeneralaGame(id: 3, name: 'Generala'),
      ]);

      await tester.pumpWidget(
        ChangeNotifierProvider<GameController>.value(
          value: gameController,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: GameListScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Generala'), findsOneWidget);
      expect(find.text('11 categorías · Planilla'), findsOneWidget);
      expect(find.byIcon(LucideIcons.dice5), findsOneWidget);
    });

    testWidgets(
        'dense full-grid mode fits 8 players simultaneously without horizontal scroll',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = GeneralaController(
        match: _makeMatch(['P1', 'P2', 'P3', 'P4', 'P5', 'P6', 'P7', 'P8']),
        store: _InMemoryStore(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapBoard(controller: controller, denseGrid: true),
      );
      await tester.pumpAndSettle();

      final horizontalScrolls = find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      );
      expect(horizontalScrolls, findsNothing);
      for (var i = 1; i <= 8; i++) {
        expect(find.text('P$i'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('GameSettings toggles Generala sheet layout mode',
        (tester) async {
      final game = GeneralaGame(id: 3, name: 'Generala');
      final gameController = _FakeGameController([game]);
      await gameController.setSelected(game);

      await tester.pumpWidget(
        ChangeNotifierProvider<GameController>.value(
          value: gameController,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const GameSettings(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Scroll'), findsOneWidget);
      expect(find.text('Completa'), findsOneWidget);
      expect(gameController.generalaDenseGrid, isFalse);

      await tester.tap(find.text('Completa'));
      await tester.pumpAndSettle();

      expect(gameController.generalaDenseGrid, isTrue);
    });
  });
}
