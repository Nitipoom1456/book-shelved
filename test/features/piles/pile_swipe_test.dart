import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/spine/spine_rest_pose.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/scatter/scatter_view.dart';
import 'package:book_shelved/features/pile/widgets/desk.dart';
import 'package:book_shelved/features/pile/widgets/pile_add_button.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:book_shelved/features/pile/widgets/turned.dart';
import 'package:book_shelved/features/pile/zoom/zoom_box.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:book_shelved/features/piles/widgets/pile_tabs.dart';
import 'package:book_shelved/features/shelf/widgets/shelf_view.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import '../pile/pile_test_kit.dart';

final Pile _work = Pile(
  id: 'work',
  name: 'Work',
  sortOrder: 1,
  createdAt: DateTime.utc(2026),
);

final Pile _later = Pile(
  id: 'later',
  name: 'Later',
  sortOrder: 2,
  createdAt: DateTime.utc(2026),
);

void main() {
  late AppDependencies deps;
  late StreamController<List<Pile>> changes;
  late List<Pile> piles;

  setUpAll(() {
    registerFallbackValue(BookStatus.dong);
    registerFallbackValue(<ScatterPosition>[]);
  });

  setUp(() {
    deps = AppDependencies();
    piles = [mainPile, _work];
    changes = StreamController.broadcast();
    when(deps.piles.watchPiles).thenAnswer((_) async* {
      yield piles;
      yield* changes.stream;
    });
  });

  tearDown(() => changes.close());

  PageController pages(WidgetTester tester) =>
      tester.widget<PageView>(find.byType(PageView)).controller!;

  String currentPile(WidgetTester tester) => tester
      .element(find.byType(PileTabs))
      .read<PilesCubit>()
      .state
      .current!
      .id;

  double width(WidgetTester tester) =>
      tester.getSize(find.byType(PageView)).width;

  Future<TestGesture> slide(
    WidgetTester tester,
    Offset from,
    double dx, {
    Duration hold = Duration.zero,
  }) async {
    final gesture = await tester.startGesture(from);
    if (hold > Duration.zero) await tester.pump(hold);
    const steps = 40;
    for (var i = 0; i < steps; i++) {
      await gesture.moveBy(Offset(dx / steps, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 200));
    return gesture;
  }

  Future<void> slideAndLift(
    WidgetTester tester,
    Offset from,
    double dx, {
    Duration hold = Duration.zero,
  }) async {
    final gesture = await slide(tester, from, dx, hold: hold);
    await gesture.up();
    await tester.pumpAndSettle();
  }

  Offset pileCenter(WidgetTester tester) => tester.getCenter(spineOf('b1'));

  testWidgets('a short drag on the pile springs back to the same pile', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));

    final gesture = await slide(
      tester,
      pileCenter(tester),
      -width(tester) * 0.25,
    );
    expect(pages(tester).page, greaterThan(0.1));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(pages(tester).page, 0);
    expect(currentPile(tester), mainPile.id);
    final screen = tester.getCenter(find.byKey(PileView.scrollKey)).dx;
    final rest = SpineRestPose.of('b0').offsetX;
    expect(
      tester.getCenter(spineOf('b0')).dx - screen - rest,
      closeTo(0, 0.01),
    );
  });

  testWidgets('the pile leans with the finger while it follows the page', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));
    final pageLeft = tester.getTopLeft(find.byType(PileView)).dx;
    final restGap =
        tester.getCenter(spineOf('b0')).dx - tester.getCenter(spineOf('b2')).dx;

    final gesture = await slide(tester, pileCenter(tester), 100);

    expect(tester.getTopLeft(find.byType(PileView)).dx, pageLeft);
    final gap =
        tester.getCenter(spineOf('b0')).dx - tester.getCenter(spineOf('b2')).dx;
    expect(gap, greaterThan(restGap + 1));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a drag past 35% of the width turns to the next pile', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));

    await slideAndLift(tester, pileCenter(tester), -width(tester) * 0.4);

    expect(pages(tester).page, 1);
    expect(currentPile(tester), 'work');
  });

  testWidgets('a drag back past 35% returns to the previous pile', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));
    await slideAndLift(tester, pileCenter(tester), -width(tester) * 0.4);

    await slideAndLift(
      tester,
      tester.getCenter(find.byType(PageView)),
      width(tester) * 0.4,
    );

    expect(pages(tester).page, 0);
    expect(currentPile(tester), mainPile.id);
  });

  testWidgets('a flick back after a long drag returns to the pile it started '
      'on', (tester) async {
    piles = [mainPile, _work, _later];
    await pumpPilePage(tester, deps, pile: pileBooks(3));
    tester.element(find.byType(PileTabs)).read<PilesCubit>().select('work');
    await tester.pumpAndSettle();
    expect(pages(tester).page, 1);

    final gesture = await slide(
      tester,
      tester.getCenter(find.byType(PageView)),
      -width(tester) * 0.6,
    );
    for (var i = 0; i < 4; i++) {
      await gesture.moveBy(
        const Offset(20, 0),
        timeStamp: Duration(milliseconds: 1000 + 8 * i),
      );
      await tester.pump(const Duration(milliseconds: 8));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expect(pages(tester).page, 1);
    expect(currentPile(tester), 'work');
  });

  testWidgets('a two-finger sideways drag turns the pile, never the page', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));
    final center = pileCenter(tester) - const Offset(0, 60);
    final top = await tester.startGesture(center - const Offset(0, 60));
    final bottom = await tester.startGesture(center + const Offset(0, 60));
    final dx = -width(tester) * 0.6;
    for (var i = 0; i < 40; i++) {
      await top.moveBy(Offset(dx / 40, 0));
      await bottom.moveBy(Offset(dx / 40, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(pages(tester).page, 0);
    expect(
      tester.widgetList<Turned>(find.byType(Turned)).first.angle,
      lessThan(0),
    );
    await top.up();
    await bottom.up();
    await tester.pumpAndSettle();

    expect(pages(tester).page, 0);
    expect(currentPile(tester), mainPile.id);
  });

  testWidgets('a short fast fling turns to the next pile', (tester) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));

    await tester.flingFrom(pileCenter(tester), const Offset(-60, 0), 2000);
    await tester.pumpAndSettle();

    expect(pages(tester).page, 1);
    expect(currentPile(tester), 'work');
  });

  testWidgets('past the last pile comes the shelf, and the shelf is the end', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));
    await slideAndLift(tester, pileCenter(tester), -width(tester) * 0.4);
    await slideAndLift(
      tester,
      tester.getCenter(find.byType(PageView)),
      -width(tester) * 0.4,
    );

    expect(pages(tester).page, 2);
    expect(find.byType(ShelfView), findsOneWidget);
    expect(
      tester.element(find.byType(PileTabs)).read<PilesCubit>().state.shelfShown,
      isTrue,
    );

    final gesture = await slide(
      tester,
      tester.getCenter(find.byType(PageView)),
      -width(tester) * 0.4,
    );
    expect(pages(tester).page, 2);
    await gesture.up();
    await tester.pumpAndSettle();

    expect(pages(tester).page, 2);
  });

  bool shelfShown(WidgetTester tester) =>
      tester.element(find.byType(PileTabs)).read<PilesCubit>().state.shelfShown;

  double opacityOf(WidgetTester tester, Finder finder) => tester
      .widget<Opacity>(
        find.ancestor(of: finder, matching: find.byType(Opacity)).first,
      )
      .opacity;

  testWidgets('the shelf tab turns to the shelf and hides the desk', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));
    expect(opacityOf(tester, find.byType(Desk)), 1);

    await tester.tap(find.bySemanticsLabel('Shelf'));
    await tester.pumpAndSettle();

    expect(pages(tester).page, 2);
    expect(shelfShown(tester), isTrue);
    expect(find.byType(ShelfView), findsOneWidget);
    expect(opacityOf(tester, find.byType(Desk)), 0);
    expect(
      tester
          .widgetList<ExcludeSemantics>(
            find.ancestor(
              of: find.byType(PileAddButton),
              matching: find.byType(ExcludeSemantics),
            ),
          )
          .any((exclude) => exclude.excluding),
      isTrue,
    );

    await tester.tap(find.bySemanticsLabel(RegExp('^Main')));
    await tester.pumpAndSettle();

    expect(pages(tester).page, 0);
    expect(shelfShown(tester), isFalse);
    expect(opacityOf(tester, find.byType(Desk)), 1);
  });

  testWidgets('the finished count under the pile opens the shelf', (
    tester,
  ) async {
    when(deps.books.watchShelf).thenAnswer(
      (_) => Stream.value([
        for (final id in ['f1', 'f2'])
          pileBook(id, status: BookStatus.finished),
      ]),
    );
    await pumpPilePage(tester, deps, pile: pileBooks(3));

    final link = tester.getSemantics(find.text('2 finished ›'));
    expect(link.label, '2 finished ›');
    expect(
      link.rect.height,
      lessThan(tester.getSize(find.text('2 finished ›')).height * 2),
    );

    await tester.tap(find.text('2 finished ›'));
    await tester.pumpAndSettle();

    expect(pages(tester).page, 2);
    expect(shelfShown(tester), isTrue);
  });

  for (final scale in [1.3, 2.0]) {
    testWidgets('the Thai count line fits at ${scale}x text', (tester) async {
      when(deps.books.watchShelf).thenAnswer(
        (_) => Stream.value([
          for (var i = 0; i < 128; i++)
            pileBook('f$i', status: BookStatus.finished),
        ]),
      );
      await pumpPilePage(
        tester,
        deps,
        pile: pileBooks(3),
        locale: const Locale('th'),
        textScaler: TextScaler.linear(scale),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('อ่านจบ 128 เล่ม ›'), findsOneWidget);
    });
  }

  testWidgets('an empty shelf leaves no link under the pile', (tester) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));

    expect(find.textContaining('finished ›'), findsNothing);
  });

  testWidgets('a vertical drag scrolls the pile and keeps the page', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(48));
    final scroll = tester
        .widget<Scrollable>(
          find.descendant(
            of: find.byKey(PileView.scrollKey),
            matching: find.byType(Scrollable),
          ),
        )
        .controller!;
    final before = scroll.offset;

    await tester.drag(find.byKey(PileView.scrollKey), const Offset(-30, 300));
    await tester.pumpAndSettle();

    expect(scroll.offset, isNot(before));
    expect(pages(tester).page, 0);
  });

  testWidgets('hold first and the drag lifts the book instead of turning', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));

    await slideAndLift(
      tester,
      pileCenter(tester),
      -width(tester) * 0.4,
      hold: const Duration(milliseconds: 500),
    );

    expect(pages(tester).page, 0);
    verifyNever(() => deps.books.changeStatus(any(), any()));
  });

  testWidgets('a cancelled swipe settles back on the pile it started on', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));

    final gesture = await slide(
      tester,
      pileCenter(tester),
      -width(tester) * 0.4,
    );
    await gesture.cancel();
    await tester.pumpAndSettle();

    expect(pages(tester).page, 0);
    expect(currentPile(tester), mainPile.id);
  });

  testWidgets('a swipe that starts on the desk turns the pile too', (
    tester,
  ) async {
    await pumpPilePage(tester, deps, pile: pileBooks(3));

    await slideAndLift(
      tester,
      tester.getCenter(find.byType(Desk)),
      -width(tester) * 0.4,
    );

    expect(pages(tester).page, 1);
  });

  testWidgets('a swipe from the system back-gesture edge is left alone', (
    tester,
  ) async {
    await pumpPilePage(
      tester,
      deps,
      pile: pileBooks(3),
      systemGestureInsets: const EdgeInsets.symmetric(horizontal: 30),
    );
    final edge = Offset(width(tester) - 10, pileCenter(tester).dy);

    await slideAndLift(tester, edge, -width(tester) * 0.5);

    expect(pages(tester).page, 0);
  });

  testWidgets('with reduce motion the swipe still turns the pile', (
    tester,
  ) async {
    await pumpPilePage(
      tester,
      deps,
      pile: pileBooks(3),
      disableAnimations: true,
    );

    await slideAndLift(tester, pileCenter(tester), -width(tester) * 0.4);

    expect(pages(tester).page, 1);
    expect(currentPile(tester), 'work');
  });

  testWidgets('zoomed out, 35% of the screen still turns, and the next pile '
      'opens at 1x', (tester) async {
    final library = await pumpPilePage(tester, deps, pile: pileBooks(48));
    final empty = Offset(
      AppMotion.restMaxOffset,
      tester.getCenter(find.byType(PileView)).dy,
    );
    await tester.tapAt(empty);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(empty);
    await tester.pumpAndSettle();
    final zoom = find.descendant(
      of: find.byType(PileView),
      matching: find.byType(ZoomBox),
    );
    expect(tester.widget<ZoomBox>(zoom).scale, lessThan(1));

    final gesture = await slide(tester, empty, -width(tester) * 0.4);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.widget<ZoomBox>(zoom).scale, lessThan(1));
    await tester.pumpAndSettle();

    expect(pages(tester).page, 1);
    library.emit();
    await tester.pumpAndSettle();
    expect(tester.widget<ZoomBox>(zoom).scale, 1);
  });

  for (final (where, start) in <(String, Offset Function(WidgetTester))>[
    (
      'the pile',
      (tester) => Offset(AppMotion.restMaxOffset, pileCenter(tester).dy),
    ),
    ('the desk', (tester) => tester.getCenter(find.byType(Desk))),
  ]) {
    testWidgets('while re-arranging, a swipe on $where keeps the page', (
      tester,
    ) async {
      await pumpPilePage(tester, deps, pile: pileBooks(3));
      pileCubitOf(tester).startRearranging();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final gesture = await slide(tester, start(tester), -width(tester) * 0.4);
      await gesture.up();
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(pages(tester).page, 0);
      expect(pileCubitOf(tester).state.rearranging, isTrue);
    });
  }

  testWidgets('a scattered pile keeps one-finger swipes to nudge its books', (
    tester,
  ) async {
    final library = await pumpPilePage(tester, deps, pile: pileBooks(10));
    pileCubitOf(tester).smash();
    await tester.pumpAndSettle();
    final before = library.scatter;

    await tester.flingFrom(
      tester.getRect(find.byType(ScatterView)).center,
      const Offset(-200, 0),
      2000,
    );
    await tester.pumpAndSettle();

    expect(pages(tester).page, 0);
    expect(library.scatter, isNot(before));
  });
}
