import 'dart:io';

import 'package:anotador/controllers/game_controller.dart';
import 'package:anotador/controllers/match_controller.dart';
import 'package:anotador/controllers/settings_controller.dart';
import 'package:anotador/l10n/app_localizations.dart';
import 'package:anotador/model/game.dart';
import 'package:anotador/model/match.dart';
import 'package:anotador/model/match_status.dart';
import 'package:anotador/model/team.dart';
import 'package:anotador/model/team_status.dart';
import 'package:anotador/model/truco_game.dart';
import 'package:anotador/pages/match_types/game_match_page.dart';
import 'package:anotador/themes/app_theme.dart';
import 'package:anotador/utils/app_data.dart';
import 'package:anotador/utils/audio_helper.dart';
import 'package:anotador/widgets/truco_board.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DelayedMatchController extends MatchController {
  _DelayedMatchController(this._testMatch);

  final Match _testMatch;
  final List<int> recordedDeltas = [];

  @override
  Match? get match => _testMatch;

  @override
  Future<void> addResult(Team team, int value) async {
    recordedDeltas.add(value);
    team.addResultSync(value);
    // Simulate slow SQLite persistence; UI must not wait on this.
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }

  @override
  Future<void> removeLatestResult(Team team) async {
    team.removeLastSync();
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
}

class _FakeAudioHelper implements AudioHelper {
  final List<String> played = [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<void> preload(Iterable<String> assetNames) async {}

  @override
  Future<void> playLocal(String name) async {
    played.add(name);
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AppData.sharedPreferences = await SharedPreferences.getInstance();
  });

  group('TrucoBoard rapid tap & no splash', () {
    testWidgets(
        'updates score optimistically on rapid taps and disables green InkWell splash',
        (tester) async {
      final game = TrucoGame(
        id: 1,
        name: 'Truco',
        targetScore: 30,
        targetScoreWins: true,
        twoHalves: true,
      );
      final us = Team(id: 1, name: 'Us', statusId: TeamStatus.PLAYING);
      final them = Team(id: 2, name: 'Them', statusId: TeamStatus.PLAYING);
      final match = Match(
        id: 10,
        game: game,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        statusId: MatchStatus.IN_PROGRES,
        isFFA: false,
        teams: [us, them],
      );
      final matchController = _DelayedMatchController(match);
      final audio = _FakeAudioHelper();

      await tester.pumpWidget(
        ChangeNotifierProvider<MatchController>.value(
          value: matchController,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: TrucoBoard(team: us, audioHelper: audio),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify board tap InkWell has no green splash or highlight.
      final boardInkWell = find.byType(InkWell).first;
      final inkWell = tester.widget<InkWell>(boardInkWell);
      expect(inkWell.splashFactory, NoSplash.splashFactory);
      expect(inkWell.splashColor, Colors.transparent);
      expect(inkWell.highlightColor, Colors.transparent);

      // Tap 5 times rapidly (every 40ms, far faster than the 500ms DB mock).
      for (var i = 0; i < 5; i++) {
        await tester.tap(boardInkWell);
        await tester.pump(const Duration(milliseconds: 40));
      }

      expect(us.lastScore, 5);
      expect(matchController.recordedDeltas, hasLength(5));
      expect(audio.played, hasLength(5));
      expect(find.text('5'), findsOneWidget);

      // Drain delayed futures cleanly.
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull);
    });
  });

  group('AudioHelper low-latency playback', () {
    final calls = <MethodCall>[];
    late Directory tempDir;

    setUp(() {
      calls.clear();
      tempDir = Directory.systemTemp.createTempSync('audio_helper_test_');
      const globalChannel = MethodChannel('xyz.luan/audioplayers.global');
      const playerChannel = MethodChannel('xyz.luan/audioplayers');
      const pathProviderChannel =
          MethodChannel('plugins.flutter.io/path_provider');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(globalChannel, (call) async => null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProviderChannel, (call) async {
        if (call.method == 'getTemporaryDirectory') {
          return tempDir.path;
        }
        return null;
      });
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(playerChannel, (call) async {
        calls.add(call);
        if (call.method == 'create' && call.arguments is Map) {
          final playerId = (call.arguments as Map)['playerId'] as String?;
          if (playerId != null) {
            final eventChannelName = 'xyz.luan/audioplayers/events/$playerId';
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                .setMockMethodCallHandler(
              MethodChannel(eventChannelName),
              (ec) async => null,
            );
          }
        }
        if (call.method == 'setSourceUrl' && call.arguments is Map) {
          final playerId = (call.arguments as Map)['playerId'] as String?;
          if (playerId != null) {
            final eventChannelName = 'xyz.luan/audioplayers/events/$playerId';
            final data = const StandardMethodCodec().encodeSuccessEnvelope(
              <String, Object?>{'event': 'audio.onPrepared', 'value': true},
            );
            Future<void>.microtask(() {
              TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                  .handlePlatformMessage(eventChannelName, data, (_) {});
            });
          }
        }
        return null;
      });
    });

    tearDown(() {
      const globalChannel = MethodChannel('xyz.luan/audioplayers.global');
      const playerChannel = MethodChannel('xyz.luan/audioplayers');
      const pathProviderChannel =
          MethodChannel('plugins.flutter.io/path_provider');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(globalChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(playerChannel, null);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProviderChannel, null);
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('preloads once with lowLatency and stops/resumes on rapid plays',
        () async {
      final helper = AudioHelper();
      await helper.preload(const ['audios/point_added.mp3']);

      final setSourceCallsBefore =
          calls.where((c) => c.method == 'setSourceUrl').length;

      await helper.playLocal('audios/point_added.mp3');
      await helper.playLocal('audios/point_added.mp3');
      await helper.playLocal('audios/point_added.mp3');

      final setSourceCallsAfter =
          calls.where((c) => c.method == 'setSourceUrl').length;
      final resumeCalls = calls.where((c) => c.method == 'resume').length;
      final stopCalls = calls.where((c) => c.method == 'stop').length;

      // Asset source is loaded only once (during preload).
      expect(setSourceCallsAfter, setSourceCallsBefore);
      expect(resumeCalls, 3);
      expect(stopCalls, greaterThanOrEqualTo(3));

      await helper.dispose();
    });
  });

  group('GameMatchScreen dense full-grid view for normal games', () {
    testWidgets(
        'fits 8 players simultaneously without horizontal scrolling and toggles cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final game = Game(
        id: 1,
        name: 'Diez mil',
        targetScore: 10000,
        targetScoreWins: true,
        isNegativeAllowed: false,
        npMinVal: 0,
        npMaxVal: 1000,
        npStep: 100,
      );
      final teams = List.generate(
        8,
        (i) => Team(
          id: i + 1,
          name: 'P${i + 1}',
          statusId: TeamStatus.PLAYING,
        )..scoreList = i == 0 ? [0, 500, 1200] : [0, 300],
      );
      final match = Match(
        id: 22,
        game: game,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        statusId: MatchStatus.IN_PROGRES,
        isFFA: true,
        teams: teams,
      );

      final gameController = GameController();
      await gameController.setBoardDenseGrid(true);
      final matchController = _DelayedMatchController(match);
      final settingsController = SettingsController();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<GameController>.value(
              value: gameController,
            ),
            ChangeNotifierProvider<MatchController>.value(
              value: matchController,
            ),
            ChangeNotifierProvider<SettingsController>.value(
              value: settingsController,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const GameMatchScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // No horizontal scrolling in dense mode.
      final horizontalLists = find.byWidgetPredicate(
        (w) => w is ListView && w.scrollDirection == Axis.horizontal,
      );
      expect(horizontalLists, findsNothing);

      for (var i = 1; i <= 8; i++) {
        expect(find.text('P$i'), findsOneWidget);
      }
      // First round never shows +delta; second round shows +700 above 1200.
      expect(find.text('+500'), findsNothing);
      expect(find.text('+300'), findsNothing);
      expect(find.text('+700'), findsOneWidget);
      expect(find.text('500'), findsOneWidget);
      expect(find.text('1200'), findsWidgets);
      expect(tester.takeException(), isNull);

      // Toggle back to scrollable via AppBar action.
      await tester.tap(find.byIcon(LucideIcons.columns3));
      await tester.pumpAndSettle();

      expect(gameController.boardDenseGrid, isFalse);
      expect(horizontalLists, findsOneWidget);
      expect(find.text('+500'), findsNothing);
      expect(find.text('+300'), findsNothing);
      expect(find.text('+700'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'TeamBoard hides delta on first round, puts +delta above total, and respects showRoundDeltas setting',
        (tester) async {
      final game = Game(
        id: 1,
        name: 'Diez mil',
        targetScore: 10000,
        targetScoreWins: true,
        isNegativeAllowed: false,
        npMinVal: 0,
        npMaxVal: 1000,
        npStep: 50,
      );
      final teams = [
        Team(
          id: 1,
          name: 'Ana',
          statusId: TeamStatus.PLAYING,
        )..scoreList = [0, 2450, 2500],
        Team(
          id: 2,
          name: 'Juan',
          statusId: TeamStatus.PLAYING,
        )..scoreList = [0, 1000],
      ];
      final match = Match(
        id: 23,
        game: game,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        statusId: MatchStatus.IN_PROGRES,
        isFFA: true,
        teams: teams,
      );

      final gameController = GameController();
      await gameController.setBoardDenseGrid(false);
      final matchController = _DelayedMatchController(match);
      final settingsController = SettingsController();
      await settingsController.setShowRoundDeltas(true);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<GameController>.value(
              value: gameController,
            ),
            ChangeNotifierProvider<MatchController>.value(
              value: matchController,
            ),
            ChangeNotifierProvider<SettingsController>.value(
              value: settingsController,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const GameMatchScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // First round shows only the cumulative score (2450 / 1000), never +2450 / +1000.
      expect(find.text('2450'), findsOneWidget);
      expect(find.text('+2450'), findsNothing);
      expect(find.text('1000'), findsNWidgets(2)); // header + latest pill
      expect(find.text('+1000'), findsNothing);

      // Second round shows +50 ABOVE 2500 in the latest pill.
      final deltaFinder = find.text('+50');
      expect(deltaFinder, findsOneWidget);
      final latestTotalY = find
          .text('2500')
          .evaluate()
          .map((e) => e.renderObject!.paintBounds.shift((e.renderObject as RenderBox).localToGlobal(Offset.zero)).center.dy)
          .reduce((a, b) => a > b ? a : b); // lower one is inside the list pill
      final deltaY = tester.getCenter(deltaFinder).dy;
      expect(deltaY, lessThan(latestTotalY));

      // Turning off showRoundDeltas hides +50.
      await settingsController.setShowRoundDeltas(false);
      await tester.pumpAndSettle();
      expect(find.text('+50'), findsNothing);
      expect(find.text('2450'), findsOneWidget);
      expect(find.text('2500'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  });
}
