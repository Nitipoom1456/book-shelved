import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/drag/spine_press_recognizer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _target = Key('target');
const _justAfterJiggle = Duration(milliseconds: 200);
const _justAfterLift = Duration(milliseconds: 460);

class _Events {
  final log = <String>[];
  final moves = <Offset>[];
  Offset? liftedAt;
  Offset? releaseVelocity;

  void listenTo(SpinePressGestureRecognizer recognizer) {
    recognizer
      ..onTap = (() => log.add('tap'))
      ..onJiggle = (() => log.add('jiggle'))
      ..onLift = _lifted
      ..onMove = ((position, _) => moves.add(position))
      ..onRelease = _released
      ..onCancel = (() => log.add('cancel'));
  }

  void _lifted(Offset position) {
    log.add('lift');
    liftedAt = position;
  }

  void _released(Offset velocity) {
    log.add('release');
    releaseVelocity = velocity;
  }
}

void main() {
  late _Events events;

  setUp(() => events = _Events());

  Future<void> pumpTarget(WidgetTester tester, {bool scrollable = false}) {
    final target = RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: {
        SpinePressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<SpinePressGestureRecognizer>(
              SpinePressGestureRecognizer.new,
              events.listenTo,
            ),
      },
      child: const SizedBox(key: _target, width: 200, height: 40),
    );
    return tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: scrollable
            ? ListView(
                children: [
                  const SizedBox(height: 100),
                  Center(child: target),
                  const SizedBox(height: 2000),
                ],
              )
            : Center(child: target),
      ),
    );
  }

  test('the timings live in AppMotion', () {
    expect(AppMotion.pressJiggleDelay, const Duration(milliseconds: 150));
    expect(AppMotion.pressLiftDelay, const Duration(milliseconds: 450));
  });

  testWidgets('a quick tap is a tap', (tester) async {
    await pumpTarget(tester);

    await tester.tap(find.byKey(_target));

    expect(events.log, ['tap']);
  });

  testWidgets('a tap still wins inside a scroll view', (tester) async {
    await pumpTarget(tester, scrollable: true);

    await tester.tap(find.byKey(_target));

    expect(events.log, ['tap']);
  });

  testWidgets('holding past the jiggle and letting go only jiggles', (
    tester,
  ) async {
    await pumpTarget(tester);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_target)),
    );
    await tester.pump(_justAfterJiggle);
    await gesture.up();
    await tester.pump(const Duration(seconds: 1));

    expect(events.log, ['jiggle']);
  });

  testWidgets('holding long enough jiggles, then lifts where the finger is', (
    tester,
  ) async {
    await pumpTarget(tester);
    final center = tester.getCenter(find.byKey(_target));

    final gesture = await tester.startGesture(center);
    await tester.pump(_justAfterJiggle);
    expect(events.log, ['jiggle']);

    await tester.pump(_justAfterLift - _justAfterJiggle);
    expect(events.log, ['jiggle', 'lift']);
    expect(events.liftedAt, center);
    await gesture.up();
  });

  testWidgets('after the lift the finger drags it and lets go', (tester) async {
    await pumpTarget(tester);
    final center = tester.getCenter(find.byKey(_target));

    final gesture = await tester.startGesture(center);
    await tester.pump(_justAfterLift);
    for (var i = 1; i <= 5; i++) {
      await gesture.moveBy(
        const Offset(20, -40),
        timeStamp: _justAfterLift + Duration(milliseconds: 16 * i),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up(
      timeStamp: _justAfterLift + const Duration(milliseconds: 96),
    );

    expect(events.moves.last, center + const Offset(100, -200));
    expect(events.log, ['jiggle', 'lift', 'release']);
    expect(events.releaseVelocity!.dy, lessThan(0));
  });

  testWidgets('moving before the lift gives the gesture to the scroll view', (
    tester,
  ) async {
    await pumpTarget(tester, scrollable: true);
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_target)),
    );
    for (var i = 0; i < 4; i++) {
      await gesture.moveBy(const Offset(0, -30));
    }
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(events.log, isEmpty);
    expect(scrollable.position.pixels, greaterThan(0));
  });

  testWidgets('a small wobble of the finger before the lift is fine', (
    tester,
  ) async {
    await pumpTarget(tester);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_target)),
    );
    await gesture.moveBy(const Offset(3, 2));
    await tester.pump(_justAfterLift);
    await gesture.up();

    expect(events.log, ['jiggle', 'lift', 'release']);
  });

  testWidgets('a cancelled pointer after the lift cancels the drag', (
    tester,
  ) async {
    await pumpTarget(tester);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_target)),
    );
    await tester.pump(_justAfterLift);
    await gesture.cancel();

    expect(events.log, ['jiggle', 'lift', 'cancel']);
  });

  testWidgets('only the first finger counts', (tester) async {
    await pumpTarget(tester);
    final center = tester.getCenter(find.byKey(_target));

    final first = await tester.startGesture(center);
    final second = await tester.startGesture(center + const Offset(10, 0));
    await tester.pump(_justAfterLift);
    await second.up();
    await first.up();

    expect(events.log, ['jiggle', 'lift', 'release']);
  });

  testWidgets('works again after a finished drag', (tester) async {
    await pumpTarget(tester);
    final center = tester.getCenter(find.byKey(_target));

    final gesture = await tester.startGesture(center);
    await tester.pump(_justAfterLift);
    await gesture.up();
    await tester.tap(find.byKey(_target));

    expect(events.log, ['jiggle', 'lift', 'release', 'tap']);
  });
}
