import 'package:anotador/widgets/quick_score/quick_score_controller.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('calculateStepForOffset', () {
    test('scales 1 -> 5 -> 10 when baseStep is 1', () {
      expect(calculateStepForOffset(0, 1), 1);
      expect(calculateStepForOffset(-20, 1), 1);
      expect(calculateStepForOffset(71.9, 1), 1);
      expect(calculateStepForOffset(-72, 1), 5);
      expect(calculateStepForOffset(120, 1), 5);
      expect(calculateStepForOffset(-155.9, 1), 5);
      expect(calculateStepForOffset(-156, 1), 10);
      expect(calculateStepForOffset(300, 1), 10);
    });

    test('scales 50 -> 100 -> 500 when baseStep is 50', () {
      expect(calculateStepForOffset(0, 50), 50);
      expect(calculateStepForOffset(-40, 50), 50);
      expect(calculateStepForOffset(-72, 50), 100);
      expect(calculateStepForOffset(100, 50), 100);
      expect(calculateStepForOffset(-156, 50), 500);
      expect(calculateStepForOffset(250, 50), 500);
    });

    test('scales 10 -> 20 -> 100 when baseStep is 10', () {
      expect(calculateStepForOffset(30, 10), 10);
      expect(calculateStepForOffset(-80, 10), 20);
      expect(calculateStepForOffset(-180, 10), 100);
    });

    test('defaults non-positive baseStep to 1', () {
      expect(calculateStepForOffset(0, 0), 1);
      expect(calculateStepForOffset(-80, -5), 5);
      expect(calculateStepForOffset(-180, 0), 10);
    });
  });

  group('formatSignedScore', () {
    test('formats positive, negative, and zero values clearly', () {
      expect(formatSignedScore(150), '+150');
      expect(formatSignedScore(-20), '-20');
      expect(formatSignedScore(0), '+0');
    });
  });

  group('QuickScoreController scrubbing', () {
    test('scrubs up to add, down to subtract, and triggers haptics accurately',
        () {
      int mediumCount = 0;
      int tickCount = 0;
      final committed = <int>[];

      final controller = QuickScoreController(
        baseStep: 1,
        onMediumImpact: () => mediumCount++,
        onSelectionTick: () => tickCount++,
        onCommit: committed.add,
      );
      addTearDown(controller.dispose);

      controller.beginScrubbing();
      expect(mediumCount, 1);
      expect(controller.isActive, isTrue);
      expect(controller.isScrubbing, isTrue);
      expect(controller.pendingPoints, 0);

      // Inside dead zone: no change and no tick.
      controller.updateScrub(-6);
      expect(controller.pendingPoints, 0);
      expect(tickCount, 0);

      // Move up through tier 1 (step=1): -22, -44, -66 -> +3.
      controller.updateScrub(-22);
      controller.updateScrub(-44);
      controller.updateScrub(-66);
      expect(controller.pendingPoints, 3);
      expect(tickCount, 3);

      // Cross into tier 2 (step=5) at -88 -> +8.
      controller.updateScrub(-88);
      expect(controller.pendingPoints, 8);
      expect(controller.state.value.activeTierStep, 5);
      expect(tickCount, 4);

      // Pull back down to -66 -> subtract 5 -> +3, no jarring snap.
      controller.updateScrub(-66);
      expect(controller.pendingPoints, 3);
      expect(controller.state.value.activeTierStep, 1);
      expect(tickCount, 5);

      // Pull further down past origin to +22 -> -1.
      controller.updateScrub(-44);
      controller.updateScrub(-22);
      controller.updateScrub(0);
      controller.updateScrub(22);
      expect(controller.pendingPoints, -1);
      expect(committed, isEmpty);
    });

    test('clamps negative scrubbing to minPending without extra ticks', () {
      int tickCount = 0;
      final controller = QuickScoreController(
        baseStep: 10,
        minPending: -20,
        onSelectionTick: () => tickCount++,
      );
      addTearDown(controller.dispose);

      controller.beginScrubbing();
      controller.updateScrub(22);
      controller.updateScrub(44);
      controller.updateScrub(66);
      expect(controller.pendingPoints, -20);
      expect(tickCount, 2);
    });

    test('endScrub with zero pending exits immediately without timer or commit',
        () {
      fakeAsync((async) {
        final committed = <int>[];
        final controller = QuickScoreController(
          baseStep: 50,
          onCommit: committed.add,
        );
        addTearDown(controller.dispose);

        controller.beginScrubbing();
        controller.updateScrub(-22);
        expect(controller.pendingPoints, 50);

        controller.updateScrub(0);
        expect(controller.pendingPoints, 0);

        controller.endScrub();
        expect(controller.isActive, isFalse);
        expect(controller.isTimerRunning, isFalse);

        async.elapse(const Duration(seconds: 5));
        expect(committed, isEmpty);
      });
    });
  });

  group('QuickScoreController auto-commit timer & fine-tuning', () {
    test('auto-commits after 1.8s idle time and resets timer on taps', () {
      fakeAsync((async) {
        int lightCount = 0;
        final committed = <int>[];
        final controller = QuickScoreController(
          baseStep: 50,
          onLightImpact: () => lightCount++,
          onCommit: committed.add,
        );
        addTearDown(controller.dispose);

        controller.beginScrubbing();
        controller.updateScrub(-22);
        controller.endScrub();
        expect(controller.pendingPoints, 50);
        // Progress bar debounces for 250ms before starting countdown.
        expect(controller.isTimerRunning, isFalse);
        async.elapse(kQuickScoreTimerStartDebounce);
        expect(controller.isTimerRunning, isTrue);

        // Wait 1.5s: should not commit yet.
        async.elapse(const Duration(milliseconds: 1500));
        expect(committed, isEmpty);

        // Tap upper half: +50 and resets debounce + countdown.
        controller.tapAdjust(isUpperHalf: true);
        expect(controller.pendingPoints, 100);
        expect(lightCount, 1);
        expect(controller.isTimerRunning, isFalse);
        async.elapse(kQuickScoreTimerStartDebounce);
        expect(controller.isTimerRunning, isTrue);

        // Advance 1.7s: still waiting because timer restarted.
        async.elapse(const Duration(milliseconds: 1700));
        expect(committed, isEmpty);

        // Tap lower half: -50 and resets debounce + countdown again.
        controller.tapAdjust(isUpperHalf: false);
        expect(controller.pendingPoints, 50);
        expect(lightCount, 2);
        expect(controller.isTimerRunning, isFalse);
        async.elapse(kQuickScoreTimerStartDebounce);
        expect(controller.isTimerRunning, isTrue);

        async.elapse(const Duration(milliseconds: 1799));
        expect(committed, isEmpty);

        // Reaches full 1.8s after countdown started -> commits!
        async.elapse(const Duration(milliseconds: 1));
        expect(committed, [50]);
        expect(controller.isActive, isFalse);
        expect(controller.pendingPoints, 0);
        expect(controller.commitPulse.value, 1);
      });
    });

    test('tapDirectStart starts pending at +baseStep with auto-commit timer',
        () {
      fakeAsync((async) {
        int lightCount = 0;
        final committed = <int>[];
        final controller = QuickScoreController(
          baseStep: 10,
          onLightImpact: () => lightCount++,
          onCommit: committed.add,
        );
        addTearDown(controller.dispose);

        controller.tapDirectStart();
        expect(lightCount, 1);
        expect(controller.isActive, isTrue);
        expect(controller.isScrubbing, isFalse);
        expect(controller.isTimerRunning, isFalse);
        expect(controller.pendingPoints, 10);

        async.elapse(kQuickScoreTimerStartDebounce);
        expect(controller.isTimerRunning, isTrue);

        async.elapse(kQuickScoreAutoCommitDuration);
        expect(committed, [10]);
      });
    });
  });

  group('QuickScoreCoordinator multi-column behavior', () {
    test(
        'activating column B immediately commits column A and cancels A timer',
        () {
      fakeAsync((async) {
        final coordinator = QuickScoreCoordinator();
        final committedA = <int>[];
        final committedB = <int>[];

        final controllerA = QuickScoreController(
          baseStep: 50,
          coordinator: coordinator,
          onCommit: committedA.add,
        );
        final controllerB = QuickScoreController(
          baseStep: 50,
          coordinator: coordinator,
          onCommit: committedB.add,
        );
        addTearDown(() {
          controllerA.dispose();
          controllerB.dispose();
        });

        controllerA.beginScrubbing();
        controllerA.updateScrub(-44);
        controllerA.endScrub();
        expect(controllerA.pendingPoints, 100);
        async.elapse(kQuickScoreTimerStartDebounce);
        expect(controllerA.isTimerRunning, isTrue);

        // User moves to column B after 500ms without waiting for A's timer.
        async.elapse(const Duration(milliseconds: 500));
        controllerB.beginScrubbing();
        expect(committedA, [100]);
        expect(controllerA.isActive, isFalse);
        expect(controllerA.isTimerRunning, isFalse);
        expect(controllerB.isActive, isTrue);

        controllerB.updateScrub(-22);
        controllerB.endScrub();
        expect(controllerB.pendingPoints, 50);

        // Verify A does NOT double-commit when its original 1.8s elapses.
        async.elapse(const Duration(milliseconds: 1400));
        expect(committedA, [100]);
        expect(committedB, isEmpty);

        // B commits after its debounce (250ms) + 1.8s countdown.
        async.elapse(const Duration(milliseconds: 650));
        expect(committedB, [50]);
        expect(committedA, [100]);
      });
    });

    test('dispose cancels pending timer without committing', () {
      fakeAsync((async) {
        final committed = <int>[];
        final controller = QuickScoreController(
          baseStep: 10,
          onCommit: committed.add,
        );

        controller.tapDirectStart();
        expect(controller.isTimerRunning, isFalse);
        async.elapse(kQuickScoreTimerStartDebounce);
        expect(controller.isTimerRunning, isTrue);

        controller.dispose();
        async.elapse(const Duration(seconds: 5));
        expect(committed, isEmpty);
        expect(controller.isDisposed, isTrue);
      });
    });

    test('cancelAll cancels every active timer without committing', () {
      fakeAsync((async) {
        final coordinator = QuickScoreCoordinator();
        final committed = <int>[];
        final controllerA = QuickScoreController(
          baseStep: 10,
          coordinator: coordinator,
          onCommit: committed.add,
        );
        addTearDown(controllerA.dispose);

        controllerA.tapDirectStart();
        coordinator.cancelAll();

        async.elapse(const Duration(seconds: 5));
        expect(committed, isEmpty);
        expect(controllerA.isActive, isFalse);
      });
    });
  });
}
