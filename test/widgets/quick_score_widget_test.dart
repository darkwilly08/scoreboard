import 'package:anotador/controllers/settings_controller.dart';
import 'package:anotador/themes/app_theme.dart';
import 'package:anotador/utils/app_data.dart';
import 'package:anotador/widgets/quick_score/quick_score_column_wrapper.dart';
import 'package:anotador/widgets/quick_score/quick_score_controller.dart';
import 'package:anotador/widgets/snackbars.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AppData.sharedPreferences = await SharedPreferences.getInstance();
  });

  group('SettingsController', () {
    test('defaults requireLongPressForQuickScore to false and persists updates',
        () async {
      final controller = SettingsController();
      expect(controller.requireLongPressForQuickScore, isFalse);

      await controller.setRequireLongPressForQuickScore(true);
      expect(controller.requireLongPressForQuickScore, isTrue);

      final reloaded = SettingsController();
      expect(reloaded.requireLongPressForQuickScore, isTrue);
    });
  });

  group('QuickScoreColumnWrapper', () {
    testWidgets('preserves ListView vertical scrolling when dragging quickly',
        (tester) async {
      final scrollController = ScrollController();
      final controller = QuickScoreController(baseStep: 1);
      addTearDown(() {
        scrollController.dispose();
        controller.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SizedBox(
              width: 200,
              height: 400,
              child: QuickScoreColumnWrapper(
                controller: controller,
                enabled: true,
                requireLongPress: true,
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: 30,
                  itemBuilder: (_, index) => SizedBox(
                    height: 50,
                    child: Center(child: Text('Row $index')),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();

      expect(scrollController.offset, greaterThan(0));
      expect(controller.isActive, isFalse);
    });

    testWidgets(
        'long press (~300ms) + vertical scrub shows pending badge and fine-tune taps work',
        (tester) async {
      final committed = <int>[];
      final controller = QuickScoreController(
        baseStep: 50,
        onCommit: committed.add,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 200,
                height: 400,
                child: QuickScoreColumnWrapper(
                  controller: controller,
                  enabled: true,
                  requireLongPress: true,
                  child: Container(color: Colors.transparent),
                ),
              ),
            ),
          ),
        ),
      );

      final center = tester.getCenter(find.byType(QuickScoreColumnWrapper));
      final gesture = await tester.startGesture(center);
      await tester.pump(const Duration(milliseconds: 350));

      expect(controller.isActive, isTrue);
      expect(controller.isScrubbing, isTrue);
      expect(find.text('+0'), findsOneWidget);

      // Drag upward to add +50 then +100.
      await gesture.moveBy(const Offset(0, -50));
      await tester.pump();
      expect(controller.pendingPoints, 100);
      expect(find.text('+100'), findsOneWidget);

      await gesture.up();
      await tester.pump();
      expect(controller.isScrubbing, isFalse);
      expect(controller.isTimerRunning, isFalse);
      await tester.pump(kQuickScoreTimerStartDebounce);
      expect(controller.isTimerRunning, isTrue);

      // Tap upper half (+50 -> +150).
      final rect = tester.getRect(find.byType(QuickScoreColumnWrapper));
      await tester.tapAt(Offset(rect.center.dx, rect.top + 80));
      await tester.pump();
      expect(controller.pendingPoints, 150);
      expect(find.text('+150'), findsOneWidget);

      // Tap lower half (-50 -> +100).
      await tester.tapAt(Offset(rect.center.dx, rect.bottom - 80));
      await tester.pump();
      expect(controller.pendingPoints, 100);
      expect(find.text('+100'), findsOneWidget);

      // Wait for debounce (250ms) + auto-commit timer (1.8s).
      await tester.pump(const Duration(milliseconds: 2150));
      expect(committed, [100]);
      expect(controller.isActive, isFalse);
    });

    testWidgets(
        'direct tap starts pending mode when requireLongPress is false',
        (tester) async {
      final committed = <int>[];
      final controller = QuickScoreController(
        baseStep: 10,
        onCommit: committed.add,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 200,
                height: 400,
                child: QuickScoreColumnWrapper(
                  controller: controller,
                  enabled: true,
                  requireLongPress: false,
                  child: Container(color: Colors.transparent),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(QuickScoreColumnWrapper));
      await tester.pump();

      expect(controller.isActive, isTrue);
      expect(controller.pendingPoints, 10);
      expect(find.text('+10'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 2150));
      expect(committed, [10]);
    });

    testWidgets(
        'tap to start then immediate drag (no hold) scrubs seamlessly from baseStep',
        (tester) async {
      final committed = <int>[];
      final controller = QuickScoreController(
        baseStep: 10,
        onCommit: committed.add,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 200,
                height: 400,
                child: QuickScoreColumnWrapper(
                  controller: controller,
                  enabled: true,
                  requireLongPress: false,
                  child: Container(color: Colors.transparent),
                ),
              ),
            ),
          ),
        ),
      );

      // First tap adds +10 and activates pending mode.
      await tester.tap(find.byType(QuickScoreColumnWrapper));
      await tester.pump();
      expect(controller.pendingPoints, 10);
      expect(controller.isTimerRunning, isFalse);

      // Immediately drag upward WITHOUT waiting 300ms.
      final center = tester.getCenter(find.byType(QuickScoreColumnWrapper));
      final gesture = await tester.startGesture(center);
      await gesture.moveBy(const Offset(0, -30));
      await gesture.moveBy(const Offset(0, -44));
      await tester.pump();

      expect(controller.isScrubbing, isTrue);
      expect(controller.pendingPoints, greaterThan(10));

      await gesture.up();
      await tester.pump();
      expect(controller.isScrubbing, isFalse);
      expect(controller.isTimerRunning, isFalse);
      await tester.pump(kQuickScoreTimerStartDebounce);
      expect(controller.isTimerRunning, isTrue);

      final expected = controller.pendingPoints;
      await tester.pump(const Duration(milliseconds: 2150));
      expect(committed, [expected]);
    });

    testWidgets(
        'immediate drag on inactive non-scrolling column works without long press when requireLongPress is false',
        (tester) async {
      final scrollController = ScrollController();
      final committed = <int>[];
      final controller = QuickScoreController(
        baseStep: 5,
        onCommit: committed.add,
      );
      addTearDown(() {
        scrollController.dispose();
        controller.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 200,
                height: 400,
                child: QuickScoreColumnWrapper(
                  controller: controller,
                  enabled: true,
                  requireLongPress: false,
                  scrollController: scrollController,
                  child: ListView(
                    controller: scrollController,
                    children: const [
                      SizedBox(height: 40, child: Center(child: Text('5'))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Drag immediately (0ms hold!) on a short non-overflowing list.
      final center = tester.getCenter(find.byType(QuickScoreColumnWrapper));
      final gesture = await tester.startGesture(center);
      await gesture.moveBy(const Offset(0, -30));
      await gesture.moveBy(const Offset(0, -44));
      await tester.pump();

      expect(controller.isActive, isTrue);
      expect(controller.isScrubbing, isTrue);
      expect(controller.pendingPoints, greaterThan(0));

      await gesture.up();
      await tester.pump(const Duration(milliseconds: 2150));
      expect(committed, isNotEmpty);
    });

    testWidgets(
        'after long press release, immediate drag (no hold) continues scrubbing from pending value',
        (tester) async {
      final committed = <int>[];
      final controller = QuickScoreController(
        baseStep: 50,
        onCommit: committed.add,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 200,
                height: 400,
                child: QuickScoreColumnWrapper(
                  controller: controller,
                  enabled: true,
                  requireLongPress: true,
                  child: Container(color: Colors.transparent),
                ),
              ),
            ),
          ),
        ),
      );

      final center = tester.getCenter(find.byType(QuickScoreColumnWrapper));
      final first = await tester.startGesture(center);
      await tester.pump(const Duration(milliseconds: 350));
      await first.moveBy(const Offset(0, -30));
      await tester.pump();
      expect(controller.pendingPoints, 50);
      await first.up();
      await tester.pump();

      // Now drag immediately without holding 300ms.
      final second = await tester.startGesture(center);
      await second.moveBy(const Offset(0, -30));
      await second.moveBy(const Offset(0, -22));
      await tester.pump();
      expect(controller.isScrubbing, isTrue);
      expect(controller.pendingPoints, 100);

      await second.up();
      await tester.pump(const Duration(milliseconds: 2150));
      expect(committed, [100]);
    });
  });

  group('showQuickScoreUndoSnackBar', () {
    testWidgets('replaces previous snackbar and triggers undo callback',
        (tester) async {
      int undoCalls = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  TextButton(
                    onPressed: () => showQuickScoreUndoSnackBar(
                      context,
                      message: 'Juan: +50',
                      undoLabel: 'Deshacer',
                      onUndo: () {},
                    ),
                    child: const Text('First'),
                  ),
                  TextButton(
                    onPressed: () => showQuickScoreUndoSnackBar(
                      context,
                      message: 'Ana: +150',
                      undoLabel: 'Deshacer',
                      onUndo: () => undoCalls++,
                    ),
                    child: const Text('Second'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('First'));
      await tester.pump();
      expect(find.text('Juan: +50'), findsOneWidget);

      await tester.tap(find.text('Second'));
      await tester.pumpAndSettle();
      expect(find.text('Juan: +50'), findsNothing);
      expect(find.text('Ana: +150'), findsOneWidget);

      await tester.tap(find.text('Deshacer'));
      await tester.pumpAndSettle();
      expect(undoCalls, 1);
    });

    testWidgets('auto-dismisses after duration even when it has an undo action',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showQuickScoreUndoSnackBar(
                  context,
                  message: 'Pepe: +10',
                  undoLabel: 'Deshacer',
                  duration: const Duration(seconds: 3),
                  onUndo: () {},
                ),
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();
      expect(find.text('Pepe: +10'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Pepe: +10'), findsNothing);
    });
  });
}
