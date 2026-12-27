import 'package:anotador/controllers/game_controller.dart';
import 'package:anotador/controllers/match_controller.dart';
import 'package:anotador/controllers/user_controller.dart';
import 'package:anotador/fragments/game_list.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/game.dart';
import 'package:anotador/model/match.dart';
import 'package:anotador/model/team.dart';
import 'package:anotador/model/user.dart';
import 'package:anotador/pages/match_preparation_page.dart';
import 'package:anotador/themes/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeGameController extends GameController {
  _FakeGameController(this._items);

  final List<Game> _items;
  final List<Game> deletedGames = [];

  @override
  List<Game>? get games => _items;

  @override
  Future<void> initGameList() async {}

  @override
  Future<void> refreshStats() async {}

  @override
  Future<void> deleteGame(Game game) async {
    deletedGames.add(game);
    _items.removeWhere((g) => g.id == game.id);
    notifyListeners();
  }
}

class _FakeUserController extends UserController {
  _FakeUserController(this._items);

  final List<User> _items;
  final List<String> createdGuests = [];

  @override
  List<User>? get players => _items;

  @override
  Future<void> initPlayerList() async {}

  @override
  Future<User?> getOwner() async {
    for (final u in _items) {
      if (u.isOwner) return u;
    }
    return null;
  }

  @override
  Future<User> findOrCreateGuest(String name) async {
    createdGuests.add(name);
    return User(
      id: 999,
      name: name,
      initial: name[0],
      favorite: false,
      isGuest: true,
    );
  }
}

class _FakeMatchController extends MatchController {
  List<Team>? startedTeams;

  @override
  Future<Match?> getMatchInProgressByGameId(int gameId) async => null;

  @override
  Future<void> start(Game game, bool ffa, List<Team> teams) async {
    startedTeams = teams;
  }
}

void main() {
  testWidgets(
      'Quick match suggests only favorite non-owner players and preserves user id when selected',
      (tester) async {
    final owner = User(id: 0, name: 'Willy', initial: 'W', favorite: true);
    final favAna = User(id: 1, name: 'Ana', initial: 'A', favorite: true);
    final nonFavBob = User(id: 2, name: 'Bob', initial: 'B', favorite: false);
    final guestCarl =
        User(id: 3, name: 'Carl', initial: 'C', favorite: true, isGuest: true);

    final game = Game(
      id: 10,
      name: 'Uno',
      targetScore: 200,
      targetScoreWins: false,
      isNegativeAllowed: true,
    );

    final gameController = _FakeGameController([game]);
    final userController =
        _FakeUserController([owner, favAna, nonFavBob, guestCarl]);
    final matchController = _FakeMatchController();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<GameController>.value(value: gameController),
          ChangeNotifierProvider<UserController>.value(value: userController),
          ChangeNotifierProvider<MatchController>.value(value: matchController),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          routes: {
            '/match/board': (_) => const Scaffold(body: Text('Board')),
          },
          home: MatchPreparationScreen(selectedGame: game),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open quick add input
    await tester.tap(find.text('Add player'));
    await tester.pumpAndSettle();

    // Only favorite non-owner, non-guest user appears
    expect(find.widgetWithText(ActionChip, 'Ana'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Bob'), findsNothing);
    expect(find.widgetWithText(ActionChip, 'Carl'), findsNothing);
    expect(find.widgetWithText(ActionChip, 'Willy'), findsNothing);

    // Filtering narrows suggestions
    await tester.enterText(find.byType(TextField), 'an');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ActionChip, 'Ana'), findsOneWidget);

    // Select Ana from favorites
    await tester.tap(find.widgetWithText(ActionChip, 'Ana'));
    await tester.pumpAndSettle();

    // Ana is now in the roster and no longer in suggestions
    expect(find.widgetWithText(ActionChip, 'Ana'), findsNothing);
    expect(find.text('Ana'), findsOneWidget);

    // Start match and confirm Ana's existing user object (id=1) is preserved
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();

    expect(userController.createdGuests, isEmpty);
    expect(matchController.startedTeams, isNotNull);
    final playerIds = matchController.startedTeams!
        .expand((t) => t.players)
        .map((p) => p.user.id)
        .toList();
    expect(playerIds, containsAll([0, 1]));
  });

  testWidgets('Long-pressing a game card confirms and soft-deletes the game',
      (tester) async {
    final game = Game(
      id: 1,
      name: 'Uno',
      targetScore: 201,
      targetScoreWins: false,
      isNegativeAllowed: true,
    );
    final gameController = _FakeGameController([game]);

    await tester.pumpWidget(
      ChangeNotifierProvider<GameController>.value(
        value: gameController,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: const Scaffold(body: GameListScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Uno'), findsOneWidget);

    await tester.longPress(find.text('Uno'));
    await tester.pumpAndSettle();

    expect(find.text('Delete game'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(gameController.deletedGames, hasLength(1));
    expect(gameController.deletedGames.first.id, 1);
    expect(find.text('Uno'), findsNothing);
  });
}
