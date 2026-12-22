import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/features/pile/drag/drag_layer.dart';
import 'package:book_shelved/features/pile/widgets/desk.dart';
import 'package:book_shelved/features/pile/widgets/focus_label.dart';
import 'package:book_shelved/features/pile/widgets/height_counter.dart';
import 'package:book_shelved/features/pile/widgets/pile_action_bar.dart';
import 'package:book_shelved/features/pile/widgets/pile_add_button.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:book_shelved/features/pile/zoom/zoom_box.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'pile_test_kit.dart';

double zoomOf(WidgetTester tester) =>
    tester.widget<ZoomBox>(find.byType(ZoomBox)).scale;

double chromeOf(WidgetTester tester, Finder finder) => tester
    .widget<AnimatedOpacity>(
      find.ancestor(of: finder, matching: find.byType(AnimatedOpacity)).first,
    )
    .opacity;

Finder pileSpines() => find.descendant(
  of: find.byType(PileView),
  matching: find.byType(BookSpine),
);

Offset emptySpot(WidgetTester tester) {
  final background = tester.renderObject(
    find.byKey(PileView.zoomBackgroundKey),
  );
  final area = tester.getRect(find.byType(PileView));
  for (var x = area.left + 4; x < area.right; x += 8) {
    final spot = Offset(x, area.center.dy);
    final path = tester.hitTestOnBinding(spot).path;
    final spine = path.any(
      (entry) =>
          entry.target is RenderCustomPaint &&
          (entry.target as RenderCustomPaint).painter is BoundSpinePainter,
    );
    if (!spine && path.any((entry) => entry.target == background)) return spot;
  }
  throw StateError('no empty spot beside the pile');
}

Future<void> doubleTapEmpty(WidgetTester tester) async {
  final spot = emptySpot(tester);
  await tester.tapAt(spot);
  await tester.pump(const Duration(milliseconds: 60));
  await tester.tapAt(spot);
  await tester.pumpAndSettle();
}

Future<List<TestGesture>> pinch(
  WidgetTester tester,
  Offset center, {
  required double from,
  required double to,
  bool release = true,
}) async {
  final top = await tester.startGesture(center - Offset(0, from / 2));
  final bottom = await tester.startGesture(center + Offset(0, from / 2));
  const steps = 10;
  for (var i = 1; i <= steps; i++) {
    final half = (from + (to - from) * i / steps) / 2;
    await top.moveTo(center - Offset(0, half));
    await bottom.moveTo(center + Offset(0, half));
    await tester.pump(const Duration(milliseconds: 16));
  }
  if (!release) return [top, bottom];
  await top.up();
  await bottom.up();
  await tester.pumpAndSettle();
  return const [];
}

String focusedTitle(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(
        of: find.byType(FocusLabel),
        matching: find.textContaining('Book '),
      ),
    )
    .data!;

void main() {
  late AppDependencies deps;

  setUpAll(() {
    registerFallbackValue(BookStatus.dong);
    registerFallbackValue(<ScatterPosition>[]);
  });

  setUp(() => deps = AppDependencies());

  group('double-tap', () {
    testWidgets('zooms out until the whole pile fits, and back to 1x', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(40));
      expect(zoomOf(tester), 1);
      expect(pileSpines().evaluate().length, lessThan(40));

      await doubleTapEmpty(tester);

      expect(zoomOf(tester), lessThan(1));
      expect(pileSpines(), findsNWidgets(40));
      final screen = Offset.zero & tester.view.physicalSize / 3;
      for (final book in pileBooks(40)) {
        final spine = tester.getRect(spineOf(book.id));
        expect(screen.contains(spine.center), isTrue, reason: book.id);
      }

      await doubleTapEmpty(tester);

      expect(zoomOf(tester), 1);
    });

    testWidgets('a short pile already fits, so it zooms in to 2x', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(3));

      await doubleTapEmpty(tester);

      expect(zoomOf(tester), AppMotion.pileMaxZoom);
    });

    testWidgets('a tap on a spine still opens it at once', (tester) async {
      await pumpPilePage(tester, deps, pile: pileBooks(40));
      await doubleTapEmpty(tester);

      await tester.tap(spineOf('b3'));
      await tester.pumpAndSettle();

      expect(find.text('detail b3'), findsOneWidget);
    });

    testWidgets('reduce motion zooms without overshooting', (tester) async {
      await pumpPilePage(
        tester,
        deps,
        pile: pileBooks(40),
        disableAnimations: true,
      );
      final spot = emptySpot(tester);
      await tester.tapAt(spot);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(spot);

      final seen = <double>[];
      for (var frame = 0; frame < 90; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        seen.add(zoomOf(tester));
      }

      final fit = seen.last;
      expect(fit, lessThan(1));
      for (final (i, zoom) in seen.indexed.skip(1)) {
        expect(zoom, lessThanOrEqualTo(seen[i - 1] + 1e-9));
        expect(zoom, greaterThanOrEqualTo(fit - 1e-9));
      }
    });
  });

  group('zoomed out', () {
    testWidgets('the desk, action bar and Add button fade and stop taps', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(40));
      expect(chromeOf(tester, find.byType(Desk)), 1);

      await doubleTapEmpty(tester);

      expect(chromeOf(tester, find.byType(Desk)), 0);
      expect(chromeOf(tester, find.byType(PileActionBar)), 0);
      expect(chromeOf(tester, find.byType(PileAddButton)), 0);
      expect(
        find.ancestor(
          of: find.byType(PileActionBar),
          matching: find.byWidgetPredicate(
            (widget) => widget is IgnorePointer && widget.ignoring,
          ),
        ),
        findsWidgets,
      );

      await doubleTapEmpty(tester);

      expect(chromeOf(tester, find.byType(Desk)), 1);
      expect(chromeOf(tester, find.byType(PileActionBar)), 1);
      expect(chromeOf(tester, find.byType(PileAddButton)), 1);
    });

    testWidgets('the height number grows', (tester) async {
      await pumpPilePage(tester, deps, pile: pileBooks(40));
      final before = tester.getRect(find.byType(HeightCounter)).height;

      await doubleTapEmpty(tester);

      expect(
        tester.getRect(find.byType(HeightCounter)).height,
        closeTo(before * AppMotion.pileZoomCounterGrow, 0.5),
      );
    });

    testWidgets('the focused book stays focused', (tester) async {
      await pumpPilePage(tester, deps, pile: pileBooks(40));
      final focused = focusedTitle(tester);

      await doubleTapEmpty(tester);
      expect(focusedTitle(tester), focused);

      await doubleTapEmpty(tester);
      expect(focusedTitle(tester), focused);
    });

    testWidgets('scrolling moves the focus line along the pile', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(40));
      await doubleTapEmpty(tester);
      final focused = focusedTitle(tester);

      await tester.drag(find.byType(PileView), const Offset(0, -200));
      await tester.pumpAndSettle();

      expect(focusedTitle(tester), isNot(focused));
    });

    testWidgets('spines turn plain when the pile is small on screen', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(48));
      expect(pileSpines().evaluate().length, lessThan(48));
      expect(
        tester.widgetList<BookSpine>(pileSpines()).every((s) => s.detailed),
        isTrue,
      );

      await doubleTapEmpty(tester);

      expect(zoomOf(tester), lessThan(AppMotion.pileZoomDetailFrom));
      expect(pileSpines(), findsNWidgets(48));
      expect(
        tester.widgetList<BookSpine>(pileSpines()).any((s) => s.detailed),
        isFalse,
      );
    });

    testWidgets('the desk comes back while a book is lifted, and takes it', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(40));
      await doubleTapEmpty(tester);
      final from = tester.getCenter(spineOf('b5'));

      final gesture = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(AppMotion.pileZoomChromeFade);
      expect(chromeOf(tester, find.byType(Desk)), 1);

      final to = tester.getCenter(find.byType(Desk));
      for (var i = 1; i <= 12; i++) {
        await gesture.moveTo(Offset.lerp(from, to, i / 12)!);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pumpAndSettle();

      verify(() => deps.books.changeStatus('b5', BookStatus.reading)).called(1);
    });
  });

  group('pinch', () {
    testWidgets('over a spine it zooms in, and never lifts or opens it', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(40));

      await pinch(tester, tester.getCenter(spineOf('b3')), from: 60, to: 150);

      expect(zoomOf(tester), greaterThan(1.5));
      expect(zoomOf(tester), lessThanOrEqualTo(AppMotion.pileMaxZoom));
      expect(find.text('detail b3'), findsNothing);
      expect(find.byKey(DragLayer.feedbackKey), findsNothing);
    });

    testWidgets('pinching in stops at the whole pile and springs back', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(40));
      await doubleTapEmpty(tester);
      final fit = zoomOf(tester);
      await doubleTapEmpty(tester);

      final center = tester.getCenter(find.byType(PileView));
      final fingers = await pinch(
        tester,
        center,
        from: 300,
        to: 20,
        release: false,
      );
      expect(zoomOf(tester), lessThan(fit));

      for (final finger in fingers) {
        await finger.up();
      }
      await tester.pumpAndSettle();

      expect(zoomOf(tester), closeTo(fit, 1e-3));
    });

    testWidgets('stops at 2x', (tester) async {
      await pumpPilePage(tester, deps, pile: pileBooks(40));

      await pinch(
        tester,
        tester.getCenter(find.byType(PileView)),
        from: 50,
        to: 400,
      );

      expect(zoomOf(tester), AppMotion.pileMaxZoom);
    });
  });

  group('the rest of the pile zooms with it', () {
    Offset fromFloor(WidgetTester tester, String id) =>
        tester.getCenter(spineOf(id)) -
        tester.getRect(find.byKey(PileView.floorKey)).topCenter;

    Future<void> zoomsWithThePile(WidgetTester tester, List<String> ids) async {
      await tester.flingFrom(emptySpot(tester), const Offset(0, -3000), 3000);
      await tester.pumpAndSettle();
      final before = {for (final id in ids) id: fromFloor(tester, id)};

      await doubleTapEmpty(tester);

      final zoom = zoomOf(tester);
      expect(zoom, lessThan(1));
      for (final id in ids) {
        final after = fromFloor(tester, id);
        expect(after.dx, closeTo(before[id]!.dx * zoom, 1), reason: id);
        expect(after.dy, closeTo(before[id]!.dy * zoom, 1), reason: id);
      }
    }

    testWidgets('books over the cap stay on the floor beside the pile', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(53));
      final spilled = [
        for (final book in pileCubitOf(tester).state.spilled) book.id,
      ];
      expect(spilled, hasLength(3));
      pileCubitOf(tester).closeOverflowCard();
      await tester.pumpAndSettle();

      await zoomsWithThePile(tester, spilled);
    });

    testWidgets('books left on the floor stay where they lie', (tester) async {
      await pumpPilePage(
        tester,
        deps,
        pile: pileBooks(40),
        scatter: const [
          ScatterPosition(bookId: 'b0', x: 0.12, y: 0.95, angle: 0.2),
          ScatterPosition(bookId: 'b1', x: 0.86, y: 0.93, angle: -0.4),
        ],
      );

      await zoomsWithThePile(tester, ['b0', 'b1']);
    });

    testWidgets('a paid pile of 100 builds only the spines on screen', (
      tester,
    ) async {
      deps.entitlements.setForDevelopment(Entitlement.lifetime);
      await pumpPilePage(tester, deps, pile: pileBooks(100));
      expect(pileCubitOf(tester).state.stack, hasLength(100));
      expect(pileSpines().evaluate().length, lessThan(100));

      await doubleTapEmpty(tester);

      expect(pileSpines(), findsNWidgets(100));
      expect(
        tester.widgetList<BookSpine>(pileSpines()).any((s) => s.detailed),
        isFalse,
      );
    });

    testWidgets('a sideways drag still sways the pile', (tester) async {
      await pumpPilePage(tester, deps, pile: pileBooks(40));
      await doubleTapEmpty(tester);
      final zoom = zoomOf(tester);
      final focused = focusedTitle(tester);
      final start = tester.getCenter(spineOf('b20'));

      final gesture = await tester.startGesture(start);
      for (var i = 1; i <= 8; i++) {
        await gesture.moveTo(start + Offset(12.0 * i, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(AppMotion.wobbleMaxLag * 2);
      expect(tester.getCenter(spineOf('b20')).dx, greaterThan(start.dx + 1));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(zoomOf(tester), zoom);
      expect(focusedTitle(tester), focused);
    });
  });
}
