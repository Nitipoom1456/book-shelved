import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/features/pile/pile_cubit.dart';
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

    testWidgets('plays one heavy haptic when the books hit', (tester) async {
      await pumpPile(tester, pile: pileBooks(20));

      await smash(tester);
      expect(haptics, isEmpty);
      await tester.pumpAndSettle();

      expect(haptics.where((haptic) => haptic == _heavy), hasLength(1));
    });

    testWidgets('books off the screen fade into a heap at the left edge', (
      tester,
    ) async {
      final library = await pumpPile(tester, pile: pileBooks(60));
      expect(spineOf('b59'), findsNothing);

      await smash(tester);
      await tester.pumpAndSettle();

      final heaped = [
        for (final position in library.scatter)
          if (position.x < 0) position.bookId,
      ];
      expect(heaped, contains('b59'));
      expect(
        heaped.length,
        greaterThanOrEqualTo(60 - AppMotion.smashMaxBodies),
      );
      final rect = tester.getRect(spineOf('b59'));
      expect(rect.left, lessThan(scatterArea(tester).left));
      expect(
        rect.right - scatterArea(tester).left,
        closeTo(AppMotion.smashHeapReveal, 12),
      );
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
