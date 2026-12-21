import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/glass/glass_quality.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/features/pile/drag/drag_layer.dart';
import 'package:book_shelved/features/pile/pile_cubit.dart';
import 'package:book_shelved/features/pile/scatter/scatter_particles.dart';
import 'package:book_shelved/features/pile/scatter/scatter_view.dart';
import 'package:book_shelved/features/pile/widgets/desk.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'pile_test_kit.dart';

const _heavy = 'HapticFeedbackType.heavyImpact';

void main() {
  late AppDependencies deps;
  late List<Object?> haptics;

  setUpAll(() {
    registerFallbackValue(BookStatus.dong);
    registerFallbackValue(<ScatterPosition>[]);
  });

  setUp(
    () =>
        deps = AppDependencies()
          ..entitlements.setForDevelopment(Entitlement.lifetime),
  );

  Future<PileLibrary> pumpPile(
    WidgetTester tester, {
    required List<Book> pile,
    List<ScatterPosition>? scatter,
    bool disableAnimations = false,
    PileLibrary? library,
  }) {
    haptics = [];
    return pumpPilePage(
      tester,
      deps,
      pile: pile,
      scatter: scatter,
      disableAnimations: disableAnimations,
      library: library,
      haptics: haptics,
    );
  }

  PileCubit cubitOf(WidgetTester tester) => pileCubitOf(tester);

  Future<void> smash(WidgetTester tester) async {
    cubitOf(tester).smash();
    await tester.pump();
    await tester.pump();
    await tester.pump();
  }

  Rect scatterArea(WidgetTester tester) =>
      tester.getRect(find.byType(ScatterView));

  Rect floorOf(WidgetTester tester) =>
      tester.getRect(find.byKey(ScatterView.floorKey));

  double zoomOf(WidgetTester tester) => tester
      .widget<Transform>(find.byKey(ScatterView.cameraKey))
      .transform
      .storage[0];

  ScatterParticles particlesOf(WidgetTester tester) =>
      (tester
                  .widget<CustomPaint>(
                    find.byWidgetPredicate(
                      (widget) =>
                          widget is CustomPaint &&
                          widget.painter is ScatterParticlesPainter,
                    ),
                  )
                  .painter!
              as ScatterParticlesPainter)
          .particles;

  Offset emptySpot(WidgetTester tester) {
    final background = tester.renderObject(
      find.byKey(ScatterView.backgroundKey),
    );
    final area = scatterArea(tester);
    for (var y = area.center.dy; y > area.top; y -= 12) {
      for (var x = area.left + 12; x < area.right; x += 12) {
        final spot = Offset(x, y);
        final hits = tester.hitTestOnBinding(spot).path;
        if (hits.any((hit) => hit.target == background)) return spot;
      }
    }
    throw StateError('no empty spot');
  }

  Future<void> doubleTap(WidgetTester tester, Offset at) async {
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(at);
    await tester.pumpAndSettle();
  }

  Future<void> frames(WidgetTester tester, Duration length) async {
    for (
      var elapsed = Duration.zero;
      elapsed < length;
      elapsed += const Duration(milliseconds: 16)
    ) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  group('smash', () {
    testWidgets('the fall starts from exactly where the spines were', (
      tester,
    ) async {
      await pumpPile(tester, pile: pileBooks(5));
      final before = {
        for (final id in ['b0', 'b2', 'b4']) id: tester.getCenter(spineOf(id)),
      };

      await smash(tester);

      expect(find.byType(ScatterView), findsOneWidget);
      expect(find.byType(PileView), findsNothing);
      for (final MapEntry(key: id, value: center) in before.entries) {
        expect(tester.getCenter(spineOf(id)).dx, closeTo(center.dx, 0.5));
        expect(tester.getCenter(spineOf(id)).dy, closeTo(center.dy, 0.5));
      }
    });

    testWidgets('the pile tips over and the books come to rest scattered', (
      tester,
    ) async {
      final library = await pumpPile(tester, pile: pileBooks(8));
      final top = tester.getCenter(spineOf('b0'));

      await smash(tester);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.getCenter(spineOf('b0')), isNot(top));

      await tester.pumpAndSettle();

      final area = scatterArea(tester);
      final floor = floorOf(tester).top;
      for (final book in pileBooks(8)) {
        final center = tester.getCenter(spineOf(book.id));
        expect(center.dx, inInclusiveRange(area.left, area.right));
        expect(center.dy, inInclusiveRange(area.top, floor));
      }
      expect(library.saves, 1);
      expect(
        library.scatter.map((p) => p.bookId),
        unorderedEquals([for (final book in pileBooks(8)) book.id]),
      );
    });

    testWidgets('the pile leans and trembles before it falls', (tester) async {
      await pumpPile(tester, pile: pileBooks(5));
      final top = tester.getCenter(spineOf('b0'));

      await smash(tester);
      await frames(tester, AppMotion.smashBuildUp ~/ 2);

      final leaning = tester.getCenter(spineOf('b0'));
      expect(leaning, isNot(top));
      expect((leaning - top).distance, lessThan(30));

      await frames(tester, AppMotion.smashBuildUp + AppMotion.smashSlowStart);
      expect((tester.getCenter(spineOf('b0')) - top).distance, greaterThan(30));
    });

    testWidgets('everything has settled 1.5 s after the fall starts', (
      tester,
    ) async {
      final library = await pumpPile(tester, pile: pileBooks(20));

      await smash(tester);
      await frames(
        tester,
        AppMotion.smashBuildUp +
            AppMotion.smashMaxDuration +
            const Duration(milliseconds: 100),
      );

      expect(library.saves, 1);
    });

    testWidgets('a haptic for each book that lands, at most six', (
      tester,
    ) async {
      await pumpPile(tester, pile: pileBooks(20));

      await smash(tester);
      expect(haptics, isEmpty);
      await tester.pumpAndSettle();

      expect(haptics, hasLength(AppMotion.smashHapticCap));
    });

    testWidgets('one thud plays, and none with the sound off', (tester) async {
      await pumpPile(tester, pile: pileBooks(8));
      await smash(tester);
      await tester.pumpAndSettle();
      expect(deps.gong.thuds, hasLength(1));
      expect(deps.gong.thuds.single, inInclusiveRange(0.4, 1));

      await tester.pumpWidget(const SizedBox());
      deps = AppDependencies()
        ..entitlements.setForDevelopment(Entitlement.lifetime)
        ..gong.soundOn = false;
      await pumpPile(tester, pile: pileBooks(8));
      await smash(tester);
      await tester.pumpAndSettle();
      expect(deps.gong.thuds, isEmpty);
    });

    testWidgets('the camera shakes as the books land', (tester) async {
      await pumpPile(tester, pile: pileBooks(12));

      await smash(tester);
      var shake = 0.0;
      for (var frame = 0; frame < 120; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        final camera = tester
            .widget<Transform>(find.byKey(ScatterView.cameraKey))
            .transform;
        shake = math.max(shake, camera.getTranslation().y.abs());
      }

      expect(shake, greaterThan(0.5));
      expect(shake, lessThanOrEqualTo(AppMotion.smashShakeOffset));
    });

    testWidgets('dust puffs up and pages flutter out as the books land', (
      tester,
    ) async {
      await pumpPile(tester, pile: pileBooks(12));

      await smash(tester);
      var dust = 0;
      var pages = 0;
      for (var frame = 0; frame < 120; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        dust = math.max(dust, particlesOf(tester).dustCount);
        pages = math.max(pages, particlesOf(tester).pageCount);
      }

      expect(dust, inInclusiveRange(1, AppMotion.smashDustMax));
      expect(pages, inInclusiveRange(1, AppMotion.smashPagesMax));
      await tester.pumpAndSettle();
      expect(particlesOf(tester).isEmpty, isTrue);
    });

    testWidgets('no dust or pages when glass is solid', (tester) async {
      haptics = [];
      await pumpPilePage(
        tester,
        deps,
        pile: pileBooks(12),
        haptics: haptics,
        glass: GlassQuality.solid,
      );

      await smash(tester);
      for (var frame = 0; frame < 120; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(particlesOf(tester).isEmpty, isTrue);
      }
      expect(haptics, isNotEmpty);
    });

    testWidgets('books off the screen land for real, and the camera zooms '
        'out to show every book', (tester) async {
      final library = await pumpPile(tester, pile: pileBooks(50));
      expect(spineOf('b49'), findsNothing);

      await smash(tester);
      await tester.pumpAndSettle();

      expect(zoomOf(tester), lessThan(1));
      expect(zoomOf(tester), greaterThanOrEqualTo(AppMotion.smashMinZoom));
      final area = scatterArea(tester);
      final floor = floorOf(tester).top;
      for (final book in pileBooks(50)) {
        final center = tester.getCenter(spineOf(book.id));
        expect(center.dx, inInclusiveRange(area.left, area.right));
        expect(center.dy, inInclusiveRange(area.top, floor + 1));
      }
      expect(library.scatter, hasLength(50));
      expect(library.scatter.where((p) => p.x < 0 || p.x > 1), isNotEmpty);
    });

    testWidgets('reopening the pile restores the scatter from the repository', (
      tester,
    ) async {
      final library = await pumpPile(tester, pile: pileBooks(8));
      await smash(tester);
      await tester.pumpAndSettle();
      final scattered = {
        for (final book in pileBooks(8))
          book.id: tester.getCenter(spineOf(book.id)),
      };

      await tester.pumpWidget(const SizedBox());
      await pumpPile(tester, pile: pileBooks(8), library: library);

      expect(find.byType(ScatterView), findsOneWidget);
      for (final MapEntry(key: id, value: center) in scattered.entries) {
        expect(tester.getCenter(spineOf(id)).dx, closeTo(center.dx, 0.5));
        expect(tester.getCenter(spineOf(id)).dy, closeTo(center.dy, 0.5));
      }
      expect(library.saves, 1);
    });
  });

  group('while scattered', () {
    Future<PileLibrary> scattered(
      WidgetTester tester, {
      int count = 6,
      bool disableAnimations = false,
    }) async {
      final library = await pumpPile(
        tester,
        pile: pileBooks(count),
        disableAnimations: disableAnimations,
      );
      await smash(tester);
      await tester.pumpAndSettle();
      return library;
    }

    testWidgets('a tap opens the book', (tester) async {
      await scattered(tester);
      final id = onTop(tester, pileBooks(6));

      await tester.tap(spineOf(id));
      await tester.pumpAndSettle();

      expect(find.text('detail $id'), findsOneWidget);
    });

    testWidgets('a scattered book is a button named after it', (tester) async {
      final handle = tester.ensureSemantics();
      await scattered(tester);

      expect(find.bySemanticsLabel('Book b3, Someone'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('press and hold lifts a book, and the desk takes it', (
      tester,
    ) async {
      final library = await scattered(tester);
      final id = onTop(tester, pileBooks(6));
      final from = tester.getCenter(spineOf(id));

      final gesture = await tester.startGesture(from);
      await tester.pump(AppMotion.pressLiftDelay + AppMotion.quick);
      final desk = tester.getCenter(find.byType(Desk));
      for (var i = 1; i <= 12; i++) {
        await gesture.moveTo(Offset.lerp(from, desk, i / 12)!);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pumpAndSettle();

      verify(() => deps.books.changeStatus(id, BookStatus.reading)).called(1);
      expect(library.scatter.map((p) => p.bookId), isNot(contains(id)));
      expect(find.byType(ScatterView), findsOneWidget);
    });

    testWidgets('a new book falls in among the scattered books', (
      tester,
    ) async {
      final library = await scattered(tester);

      library.add(pileBook('new'));
      await tester.pump();
      await tester.pump();

      final area = scatterArea(tester);
      expect(tester.getRect(spineOf('new')).bottom, lessThan(area.top));

      await tester.pumpAndSettle();

      final center = tester.getCenter(spineOf('new'));
      expect(center.dy, inInclusiveRange(area.top, floorOf(tester).top));
      expect(library.scatter.map((p) => p.bookId), contains('new'));
      expect(library.saves, 2);
    });

    testWidgets('a swipe nudges the books and saves where they end up', (
      tester,
    ) async {
      final library = await scattered(tester);
      final before = library.scatter;

      await tester.flingFrom(
        scatterArea(tester).center,
        const Offset(200, 0),
        2000,
      );
      await tester.pumpAndSettle();

      expect(library.saves, 2);
      expect(library.scatter, isNot(before));
    });

    testWidgets('double tap toggles between all the books and 1x', (
      tester,
    ) async {
      await pumpPile(tester, pile: pileBooks(30));
      await smash(tester);
      await tester.pumpAndSettle();
      final fit = zoomOf(tester);
      expect(fit, lessThan(1));

      await doubleTap(tester, emptySpot(tester));
      expect(zoomOf(tester), closeTo(1, 0.001));

      await doubleTap(tester, emptySpot(tester));
      expect(zoomOf(tester), closeTo(fit, 0.001));
    });

    testWidgets('pinch zooms, from 0.4x up to 2x', (tester) async {
      await scattered(tester);
      final center = scatterArea(tester).center;

      Future<void> pinch(double from, double to) async {
        final a = await tester.startGesture(center - Offset(from, 0));
        final b = await tester.startGesture(center + Offset(from, 0));
        for (var i = 1; i <= 10; i++) {
          final spread = from + (to - from) * i / 10;
          await a.moveTo(center - Offset(spread, 0));
          await b.moveTo(center + Offset(spread, 0));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await a.up();
        await b.up();
        await tester.pumpAndSettle();
      }

      await pinch(40, 160);
      expect(zoomOf(tester), AppMotion.smashMaxZoom);

      await pinch(160, 10);
      expect(zoomOf(tester), AppMotion.smashMinZoom);
    });

    testWidgets('one finger pans when there is more to see', (tester) async {
      await pumpPile(tester, pile: pileBooks(30));
      await smash(tester);
      await tester.pumpAndSettle();
      await doubleTap(tester, emptySpot(tester));
      final floor = floorOf(tester);

      await tester.dragFrom(emptySpot(tester), const Offset(-120, 0));
      await tester.pumpAndSettle();

      expect(floorOf(tester).left, lessThan(floor.left - 60));
    });

    testWidgets('a tap still opens a book when zoomed out', (tester) async {
      await pumpPile(tester, pile: pileBooks(30));
      await smash(tester);
      await tester.pumpAndSettle();
      expect(zoomOf(tester), lessThan(1));
      final id = onTop(tester, pileBooks(30));

      await tester.tap(spineOf(id));
      await tester.pumpAndSettle();

      expect(find.text('detail $id'), findsOneWidget);
    });

    testWidgets('a book lifted while zoomed out grows from its zoomed size', (
      tester,
    ) async {
      await pumpPile(tester, pile: pileBooks(30));
      await smash(tester);
      await tester.pumpAndSettle();
      final id = onTop(tester, pileBooks(30));
      final resting = tester.getRect(spineOf(id));

      final gesture = await tester.startGesture(resting.center);
      await tester.pump(AppMotion.pressLiftDelay);
      await tester.pump(const Duration(milliseconds: 1));
      final lifted = tester.getRect(
        find
            .descendant(
              of: find.byKey(DragLayer.feedbackKey),
              matching: find.byType(BookSpine),
            )
            .first,
      );

      expect(lifted.width, closeTo(resting.width, resting.width * 0.15));
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('after one book is gathered, every book left on the floor '
        'is still on screen', (tester) async {
      await pumpPile(tester, pile: pileBooks(30));
      await smash(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Re-arrange'));
      await tester.pumpAndSettle();
      final id = onTop(tester, pileBooks(30));

      await tester.tap(spineOf(id));
      await frames(tester, const Duration(seconds: 3));

      expect(find.byType(ScatterView), findsNothing);
      final pile = tester.getRect(find.byType(PileView));
      for (final book in pileBooks(30)) {
        if (book.id == id) continue;
        final center = tester.getCenter(spineOf(book.id));
        expect(center.dx, inInclusiveRange(pile.left, pile.right));
        expect(
          center.dy,
          inInclusiveRange(
            pile.top + AppSizes.pileActionBarHeight,
            pile.bottom,
          ),
        );
      }
    });

    testWidgets('the pile cannot be smashed again', (tester) async {
      final library = await scattered(tester);

      await smash(tester);
      await tester.pumpAndSettle();

      expect(library.saves, 1);
    });
  });

  group('with reduce motion', () {
    testWidgets('the books cross-fade into a loose grid, standing up', (
      tester,
    ) async {
      final library = await pumpPile(
        tester,
        pile: pileBooks(6),
        disableAnimations: true,
      );

      await smash(tester);
      await tester.pump(AppMotion.smashReduced ~/ 2);

      expect(find.byType(PileView), findsOneWidget);
      expect(find.byType(ScatterView), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.byType(PileView), findsNothing);
      for (final book in pileBooks(6)) {
        final rect = tester.getRect(spineOf(book.id));
        expect(rect.height, greaterThan(rect.width));
      }
      for (final position in library.scatter) {
        expect(
          (position.angle + math.pi / 2).abs() * 180 / math.pi,
          lessThanOrEqualTo(AppMotion.smashGridMaxRotationDegrees),
        );
      }
      expect(haptics.where((haptic) => haptic == _heavy), isEmpty);
    });

    testWidgets('a new book fades in at the next spot in the grid', (
      tester,
    ) async {
      final library = await pumpPile(
        tester,
        pile: pileBooks(3),
        disableAnimations: true,
      );
      await smash(tester);
      await tester.pumpAndSettle();
      final last = tester.getRect(spineOf('b0'));

      library.add(pileBook('new'));
      await tester.pumpAndSettle();

      final added = tester.getRect(spineOf('new'));
      expect(added.bottom, closeTo(last.bottom, 3));
      expect(added.left, greaterThan(last.right));
      expect(library.scatter.map((p) => p.bookId), contains('new'));
    });
  });

  testWidgets('the Smash button knocks the pile over', (tester) async {
    await pumpPile(tester, pile: pileBooks(4));

    await tester.tap(find.text('Smash'));
    await tester.pumpAndSettle();

    expect(find.byType(ScatterView), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Smash'))
          .onPressed,
      isNull,
    );
  });
}
