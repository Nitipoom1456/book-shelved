import 'dart:async';
import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/pile/pile_cubit.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:book_shelved/features/pile/scatter/scatter_view.dart';
import 'package:book_shelved/features/pile/widgets/desk.dart';
import 'package:book_shelved/features/pile/widgets/pile_header.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

const _phone = Size(393, 852);
const _heavy = 'HapticFeedbackType.heavyImpact';

Book _book(String id, {BookStatus status = BookStatus.dong}) => Book(
  id: id,
  title: 'Book $id',
  authors: const ['Someone'],
  status: status,
  pileId: Pile.defaultId,
  addedAt: DateTime.utc(2026, 12, 10),
  pageCount: 300,
);

List<Book> _books(int count) => [for (var i = 0; i < count; i++) _book('b$i')];

Finder _spineOf(String id) => find.byWidgetPredicate(
  (widget) => widget is BookSpine && widget.book.id == id,
);

String _onTop(WidgetTester tester, Iterable<Book> books) =>
    books.map((book) => book.id).firstWhere((id) {
      final spine = tester.renderObject(_spineOf(id));
      return tester
          .hitTestOnBinding(tester.getCenter(_spineOf(id)))
          .path
          .any((entry) => entry.target == spine);
    });

class _Library {
  new(this.deps, {required List<Book> pile, List<ScatterPosition>? scatter})
    : _pile = [...pile],
      _scatter = [...?scatter] {
    when(() => deps.books.watchPile(any())).thenAnswer((_) => _pileOut.stream);
    when(deps.books.watchDesk).thenAnswer((_) => _deskOut.stream);
    when(() => deps.piles.watchScatter(any()))
        .thenAnswer((_) => _scatterOut.stream);
    when(() => deps.piles.saveScatter(any(), any())).thenAnswer((call) async {
      saves++;
      _scatter
        ..clear()
        ..addAll(call.positionalArguments[1] as List<ScatterPosition>);
      _scatterOut.add(List.of(_scatter));
    });
    when(() => deps.piles.resetOrder(any())).thenAnswer((_) async {
      _scatter.clear();
      _scatterOut.add(const []);
    });
    when(() => deps.books.changeStatus(any(), any())).thenAnswer((call) async {
      final [id as String, status as BookStatus] = call.positionalArguments;
      final moved = _book(id, status: status);
      _pile.removeWhere((book) => book.id == id);
      _scatter.removeWhere((position) => position.bookId == id);
      if (status == BookStatus.reading) _desk.add(moved);
      emit();
      _scatterOut.add(List.of(_scatter));
      return moved;
    });
  }

  final AppDependencies deps;
  final List<Book> _pile;
  final List<ScatterPosition> _scatter;
  final _desk = <Book>[];
  int saves = 0;
  final _pileOut = StreamController<List<Book>>.broadcast();
  final _deskOut = StreamController<List<Book>>.broadcast();
  final _scatterOut = StreamController<List<ScatterPosition>>.broadcast();

  List<ScatterPosition> get scatter => List.of(_scatter);

  void add(Book book) {
    _pile.insert(0, book);
    emit();
  }

  void emit() {
    _pileOut.add(List.of(_pile));
    _deskOut.add(List.of(_desk));
  }

  void emitScatter() => _scatterOut.add(List.of(_scatter));

  Future<void> close() async {
    await _pileOut.close();
    await _deskOut.close();
    await _scatterOut.close();
  }
}

void main() {
  late AppDependencies deps;
  late List<Object?> haptics;

  setUpAll(() {
    registerFallbackValue(BookStatus.dong);
    registerFallbackValue(<ScatterPosition>[]);
  });

  setUp(() => deps = AppDependencies());

  Future<_Library> pumpPile(
    WidgetTester tester, {
    required List<Book> pile,
    List<ScatterPosition>? scatter,
    bool disableAnimations = false,
    _Library? library,
  }) async {
    final shelf = library ?? _Library(deps, pile: pile, scatter: scatter);
    if (library == null) addTearDown(shelf.close);
    haptics = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments);
        }
        return null;
      },
    );
    tester.view
      ..physicalSize = _phone * 3
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const PilePage(),
          routes: [
            GoRoute(
              path: 'book/:id',
              builder: (context, state) =>
                  Text('detail ${state.pathParameters['id']}'),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: deps.providers,
        child: MediaQuery(
          data: MediaQueryData(
            size: _phone,
            disableAnimations: disableAnimations,
          ),
          child: MaterialApp.router(
            key: UniqueKey(),
            routerConfig: router,
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      ),
    );
    shelf
      ..emit()
      ..emitScatter();
    await tester.pumpAndSettle();
    return shelf;
  }

  PileCubit cubitOf(WidgetTester tester) =>
      tester.element(find.byType(PileHeader)).read<PileCubit>();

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
      await pumpPile(tester, pile: _books(5));
      final before = {
        for (final id in ['b0', 'b2', 'b4']) id: tester.getCenter(_spineOf(id)),
      };

      await smash(tester);

      expect(find.byType(ScatterView), findsOneWidget);
      expect(find.byType(PileView), findsNothing);
      for (final MapEntry(key: id, value: center) in before.entries) {
        expect(tester.getCenter(_spineOf(id)).dx, closeTo(center.dx, 0.5));
        expect(tester.getCenter(_spineOf(id)).dy, closeTo(center.dy, 0.5));
      }
    });

    testWidgets('the pile tips over and the books come to rest scattered', (
      tester,
    ) async {
      final library = await pumpPile(tester, pile: _books(8));
      final top = tester.getCenter(_spineOf('b0'));

      await smash(tester);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.getCenter(_spineOf('b0')), isNot(top));

      await tester.pumpAndSettle();

      final area = scatterArea(tester);
      final floor = floorOf(tester).top;
      for (final book in _books(8)) {
        final center = tester.getCenter(_spineOf(book.id));
        expect(center.dx, inInclusiveRange(area.left, area.right));
        expect(center.dy, inInclusiveRange(area.top, floor));
      }
      expect(library.saves, 1);
      expect(
        library.scatter.map((p) => p.bookId),
        unorderedEquals([for (final book in _books(8)) book.id]),
      );
    });

    testWidgets('plays one heavy haptic when the books hit', (tester) async {
      await pumpPile(tester, pile: _books(20));

      await smash(tester);
      expect(haptics, isEmpty);
      await tester.pumpAndSettle();

      expect(haptics.where((haptic) => haptic == _heavy), hasLength(1));
    });

    testWidgets('books off the screen fade into a heap at the left edge', (
      tester,
    ) async {
      final library = await pumpPile(tester, pile: _books(60));
      expect(_spineOf('b59'), findsNothing);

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
      final rect = tester.getRect(_spineOf('b59'));
      expect(rect.left, lessThan(scatterArea(tester).left));
      expect(
        rect.right - scatterArea(tester).left,
        closeTo(AppMotion.smashHeapReveal, 12),
      );
    });

    testWidgets('reopening the pile restores the scatter from the repository', (
      tester,
    ) async {
      final library = await pumpPile(tester, pile: _books(8));
      await smash(tester);
      await tester.pumpAndSettle();
      final scattered = {
        for (final book in _books(8))
          book.id: tester.getCenter(_spineOf(book.id)),
      };

      await tester.pumpWidget(const SizedBox());
      await pumpPile(tester, pile: _books(8), library: library);

      expect(find.byType(ScatterView), findsOneWidget);
      for (final MapEntry(key: id, value: center) in scattered.entries) {
        expect(tester.getCenter(_spineOf(id)).dx, closeTo(center.dx, 0.5));
        expect(tester.getCenter(_spineOf(id)).dy, closeTo(center.dy, 0.5));
      }
      expect(library.saves, 1);
    });
  });

  group('while scattered', () {
    Future<_Library> scattered(
      WidgetTester tester, {
      int count = 6,
      bool disableAnimations = false,
    }) async {
      final library = await pumpPile(
        tester,
        pile: _books(count),
        disableAnimations: disableAnimations,
      );
      await smash(tester);
      await tester.pumpAndSettle();
      return library;
    }

    testWidgets('a tap opens the book', (tester) async {
      await scattered(tester);
      final id = _onTop(tester, _books(6));

      await tester.tap(_spineOf(id));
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
      final id = _onTop(tester, _books(6));
      final from = tester.getCenter(_spineOf(id));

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

      library.add(_book('new'));
      await tester.pump();
      await tester.pump();

      final area = scatterArea(tester);
      expect(tester.getRect(_spineOf('new')).bottom, lessThan(area.top));

      await tester.pumpAndSettle();

      final center = tester.getCenter(_spineOf('new'));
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
        pile: _books(6),
        disableAnimations: true,
      );

      await smash(tester);
      await tester.pump(AppMotion.smashReduced ~/ 2);

      expect(find.byType(PileView), findsOneWidget);
      expect(find.byType(ScatterView), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.byType(PileView), findsNothing);
      for (final book in _books(6)) {
        final rect = tester.getRect(_spineOf(book.id));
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
        pile: _books(3),
        disableAnimations: true,
      );
      await smash(tester);
      await tester.pumpAndSettle();
      final last = tester.getRect(_spineOf('b0'));

      library.add(_book('new'));
      await tester.pumpAndSettle();

      final added = tester.getRect(_spineOf('new'));
      expect(added.bottom, closeTo(last.bottom, 3));
      expect(added.left, greaterThan(last.right));
      expect(library.scatter.map((p) => p.bookId), contains('new'));
    });
  });

  testWidgets('in debug builds, holding the header smashes and restacks', (
    tester,
  ) async {
    await pumpPile(tester, pile: _books(4));

    await tester.longPress(find.byType(PileHeader));
    await tester.pumpAndSettle();
    expect(find.byType(ScatterView), findsOneWidget);

    await tester.longPress(find.byType(PileHeader));
    await tester.pumpAndSettle();
    expect(find.byType(PileView), findsOneWidget);
    verify(() => deps.piles.resetOrder(Pile.defaultId)).called(1);
  });
}
