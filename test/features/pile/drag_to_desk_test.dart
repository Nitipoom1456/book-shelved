import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/pile/drag/drag_layer.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:book_shelved/features/pile/widgets/desk.dart';
import 'package:book_shelved/features/pile/widgets/focus_label.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:book_shelved/features/shelf/widgets/shelf_flight_layer.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

const _phone = Size(393, 852);
const _lifted = Duration(milliseconds: 500);
const _light = 'HapticFeedbackType.lightImpact';
const _medium = 'HapticFeedbackType.heavyImpact';

Book _book(String id, {BookStatus status = BookStatus.dong}) => Book(
  id: id,
  title: 'Book $id',
  authors: const ['Someone'],
  status: status,
  pileId: Pile.defaultId,
  addedAt: DateTime.utc(2026, 12, 10),
  pageCount: 300,
);

Finder _pileSpine(String id) => find.descendant(
  of: find.byType(PileView),
  matching: find.byWidgetPredicate(
    (widget) => widget is BookSpine && widget.book.id == id,
  ),
);

Finder _deskCover(String id) => find.descendant(
  of: find.byType(Desk),
  matching: find.bySemanticsLabel('Book $id, Someone'),
);

FinderBase<SemanticsNode> _nodeOf(WidgetTester tester, Finder finder) {
  final id = tester.getSemantics(finder).id;
  return find.semantics.byPredicate((node) => node.id == id);
}

final Finder _feedback = find.byKey(DragLayer.feedbackKey);

class _Library {
  new(this.deps, {required List<Book> pile, required List<Book> desk})
    : _pile = [...pile],
      _desk = [...desk] {
    when(() => deps.books.watchPile(any())).thenAnswer((_) => _pileOut.stream);
    when(deps.books.watchDesk).thenAnswer((_) => _deskOut.stream);
    when(() => deps.books.changeStatus(any(), any())).thenAnswer((call) async {
      final [id as String, status as BookStatus] = call.positionalArguments;
      final book = [..._pile, ..._desk].firstWhere((book) => book.id == id);
      final moved = _book(id, status: status);
      _pile.remove(book);
      _desk.remove(book);
      if (status == BookStatus.reading) _desk.add(moved);
      if (status == BookStatus.dong) _pile.insert(0, moved);
      emit();
      return moved;
    });
  }

  final AppDependencies deps;
  final List<Book> _pile;
  final List<Book> _desk;
  final _pileOut = StreamController<List<Book>>.broadcast();
  final _deskOut = StreamController<List<Book>>.broadcast();

  void emit() {
    _pileOut.add(List.of(_pile));
    _deskOut.add(List.of(_desk));
  }

  Future<void> close() async {
    await _pileOut.close();
    await _deskOut.close();
  }
}

void main() {
  late AppDependencies deps;
  late List<Object?> haptics;

  setUpAll(() => registerFallbackValue(BookStatus.dong));

  setUp(() => deps = AppDependencies());

  Future<_Library> pumpPile(
    WidgetTester tester, {
    List<Book> pile = const [],
    List<Book> desk = const [],
    bool disableAnimations = false,
  }) async {
    final library = _Library(deps, pile: pile, desk: desk);
    addTearDown(library.close);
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
            routerConfig: router,
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    library.emit();
    await tester.pumpAndSettle();
    return library;
  }

  Future<TestGesture> lift(WidgetTester tester, Finder finder) async {
    final gesture = await tester.startGesture(tester.getCenter(finder));
    await tester.pump(_lifted);
    return gesture;
  }

  Future<void> dragTo(
    WidgetTester tester,
    TestGesture gesture, {
    required Offset from,
    required Offset to,
  }) async {
    const steps = 12;
    for (var i = 1; i <= steps; i++) {
      await gesture.moveTo(Offset.lerp(from, to, i / steps)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> dragSpineToDesk(WidgetTester tester, String id) async {
    final from = tester.getCenter(_pileSpine(id));
    final gesture = await lift(tester, _pileSpine(id));
    await dragTo(
      tester,
      gesture,
      from: from,
      to: tester.getCenter(find.byType(Desk)),
    );
    await gesture.up();
  }

  group('from the pile to the desk', () {
    testWidgets('long-press and drag to the desk starts reading the book', (
      tester,
    ) async {
      await pumpPile(tester, pile: [_book('b0'), _book('b1'), _book('b2')]);

      await dragSpineToDesk(tester, 'b1');
      await tester.pumpAndSettle();

      verify(() => deps.books.changeStatus('b1', BookStatus.reading)).called(1);
      expect(_pileSpine('b1'), findsNothing);
      expect(_deskCover('b1'), findsOneWidget);
      expect(_feedback, findsNothing);
      expect(find.text('detail b1'), findsNothing);
    });

    testWidgets('jiggles with a light tap, then lifts with a medium one', (
      tester,
    ) async {
      await pumpPile(tester, pile: [_book('b0')]);

      final gesture = await tester.startGesture(
        tester.getCenter(_pileSpine('b0')),
      );
      await tester.pump(AppMotion.pressJiggleDelay);
      expect(haptics, [_light]);
      expect(_feedback, findsNothing);

      await tester.pump(AppMotion.pressLiftDelay - AppMotion.pressJiggleDelay);
      expect(haptics, [_light, _medium]);
      expect(_feedback, findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('letting go after the jiggle does nothing else', (
      tester,
    ) async {
      await pumpPile(tester, pile: [_book('b0')]);

      final gesture = await tester.startGesture(
        tester.getCenter(_pileSpine('b0')),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(find.text('detail b0'), findsNothing);
      expect(_feedback, findsNothing);
      verifyNever(() => deps.books.changeStatus(any(), any()));
    });

    testWidgets('the focus label steps aside while a spine is lifted', (
      tester,
    ) async {
      await pumpPile(tester, pile: [_book('b0'), _book('b1')]);
      final label = find.descendant(
        of: find.byType(FocusLabel),
        matching: find.byType(GlassSurface),
      );
      expect(label, findsOneWidget);

      final gesture = await lift(tester, _pileSpine('b1'));
      await tester.pump(AppMotion.focusLabelOut);
      await tester.pump(const Duration(milliseconds: 16));
      expect(label, findsNothing);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(label, findsOneWidget);
    });

    testWidgets('the lifted spine grows and the gap stays open', (
      tester,
    ) async {
      await pumpPile(tester, pile: [_book('b0'), _book('b1'), _book('b2')]);
      final above = tester.getCenter(_pileSpine('b0'));
      final below = tester.getCenter(_pileSpine('b2'));
      final slot = tester.getRect(_pileSpine('b1'));

      final gesture = await lift(tester, _pileSpine('b1'));
      await dragTo(
        tester,
        gesture,
        from: slot.center,
        to: slot.center + const Offset(40, -120),
      );
      await tester.pumpAndSettle();

      expect(tester.getCenter(_pileSpine('b0')), above);
      expect(tester.getCenter(_pileSpine('b2')), below);
      final hidden = tester.widget<Opacity>(
        find
            .ancestor(of: _pileSpine('b1'), matching: find.byType(Opacity))
            .first,
      );
      expect(hidden.opacity, 0);
      final lifted = tester.getRect(_feedback);
      expect(lifted.center.dy, closeTo(slot.center.dy - 120, 1));
      final scale = tester.widget<Transform>(
        find.descendant(of: _feedback, matching: find.byType(Transform)).first,
      );
      expect(
        scale.transform.getMaxScaleOnAxis(),
        closeTo(AppMotion.liftScale, 0.001),
      );
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('the desk lights up while a spine hovers over it', (
      tester,
    ) async {
      await pumpPile(tester, pile: [_book('b0')]);
      double deskScale() => tester
          .widget<AnimatedScale>(
            find.descendant(
              of: find.byType(Desk),
              matching: find.byType(AnimatedScale),
            ),
          )
          .scale;

      final from = tester.getCenter(_pileSpine('b0'));
      final gesture = await lift(tester, _pileSpine('b0'));
      await dragTo(
        tester,
        gesture,
        from: from,
        to: tester.getCenter(find.byType(Desk)),
      );
      expect(deskScale(), AppMotion.deskHoverScale);

      await dragTo(
        tester,
        gesture,
        from: tester.getCenter(find.byType(Desk)),
        to: from,
      );
      expect(deskScale(), 1);
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('dropped anywhere else, the spine goes back to its slot', (
      tester,
    ) async {
      await pumpPile(tester, pile: [_book('b0'), _book('b1')]);
      final slot = tester.getCenter(_pileSpine('b1'));

      final gesture = await lift(tester, _pileSpine('b1'));
      await dragTo(
        tester,
        gesture,
        from: slot,
        to: slot + const Offset(120, -60),
      );
      await gesture.up();
      await tester.pumpAndSettle();

      verifyNever(() => deps.books.changeStatus(any(), any()));
      expect(_feedback, findsNothing);
      expect(tester.getCenter(_pileSpine('b1')), slot);
      final shown = tester.widget<Opacity>(
        find
            .ancestor(of: _pileSpine('b1'), matching: find.byType(Opacity))
            .first,
      );
      expect(shown.opacity, 1);
    });

    testWidgets('the pile closes the gap with a spring', (tester) async {
      await pumpPile(tester, pile: [_book('b0'), _book('b1'), _book('b2')]);
      final before = tester.getCenter(_pileSpine('b0')).dy;
      final gap = SpineMetrics.thickness(_book('b'));

      await dragSpineToDesk(tester, 'b1');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final during = tester.getCenter(_pileSpine('b0')).dy;
      await tester.pumpAndSettle();
      final after = tester.getCenter(_pileSpine('b0')).dy;

      expect(after, closeTo(before + gap, 0.5));
      expect(during, greaterThan(before));
      expect(during, lessThan(after));
    });

    testWidgets('a full desk says so and sends the spine back', (tester) async {
      await pumpPile(
        tester,
        pile: [_book('b0')],
        desk: [
          for (final id in ['r1', 'r2', 'r3'])
            _book(id, status: BookStatus.reading),
        ],
      );
      final slot = tester.getCenter(_pileSpine('b0'));

      final gesture = await lift(tester, _pileSpine('b0'));
      await dragTo(
        tester,
        gesture,
        from: slot,
        to: tester.getCenter(find.byType(Desk)),
      );
      expect(find.text('Your desk holds 3 books'), findsOneWidget);
      expect(find.text('3 of 3'), findsNothing);

      await gesture.up();
      await tester.pump();
      await tester.pump(AppMotion.deskShake ~/ 4);
      final shaken = tester.widget<Transform>(
        find
            .descendant(of: find.byType(Desk), matching: find.byType(Transform))
            .first,
      );
      expect(shaken.transform.getTranslation().x, isNot(0));
      await tester.pumpAndSettle();

      verifyNever(() => deps.books.changeStatus(any(), any()));
      expect(tester.getCenter(_pileSpine('b0')), slot);
      expect(find.text('3 of 3'), findsOneWidget);
    });

    testWidgets('scrolling from a spine scrolls and never lifts it', (
      tester,
    ) async {
      await pumpPile(tester, pile: [for (var i = 0; i < 60; i++) _book('b$i')]);
      final scroll = tester.state<ScrollableState>(
        find.descendant(
          of: find.byKey(PileView.scrollKey),
          matching: find.byType(Scrollable),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(_pileSpine('b3')),
      );
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(0, -40));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(_lifted);

      expect(_feedback, findsNothing);
      expect(scroll.position.pixels, greaterThan(0));
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('still works with reduce motion', (tester) async {
      await pumpPile(
        tester,
        pile: [_book('b0'), _book('b1')],
        disableAnimations: true,
      );

      await dragSpineToDesk(tester, 'b0');
      await tester.pumpAndSettle();

      verify(() => deps.books.changeStatus('b0', BookStatus.reading)).called(1);
      expect(_deskCover('b0'), findsOneWidget);
    });

    testWidgets('screen readers can start reading without dragging', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpPile(tester, pile: [_book('b0')]);

      tester.semantics.customAction(
        _nodeOf(tester, _pileSpine('b0')),
        const CustomSemanticsAction(label: 'Start reading'),
      );
      await tester.pumpAndSettle();

      verify(() => deps.books.changeStatus('b0', BookStatus.reading)).called(1);
      handle.dispose();
    });
  });

  group('from the desk back to the pile', () {
    testWidgets('dragging a desk book onto the pile puts it back', (
      tester,
    ) async {
      await pumpPile(
        tester,
        pile: [_book('b0')],
        desk: [_book('r1', status: BookStatus.reading)],
      );
      final from = tester.getCenter(_deskCover('r1'));

      final gesture = await lift(tester, _deskCover('r1'));
      await dragTo(
        tester,
        gesture,
        from: from,
        to: tester.getCenter(find.byType(PileView)),
      );
      await gesture.up();
      await tester.pumpAndSettle();

      verify(() => deps.books.changeStatus('r1', BookStatus.dong)).called(1);
      expect(_deskCover('r1'), findsNothing);
      expect(_pileSpine('r1'), findsOneWidget);
      expect(_feedback, findsNothing);
    });

    testWidgets('dropped on the desk again, it stays on the desk', (
      tester,
    ) async {
      await pumpPile(tester, desk: [_book('r1', status: BookStatus.reading)]);
      final from = tester.getCenter(_deskCover('r1'));

      final gesture = await lift(tester, _deskCover('r1'));
      await dragTo(
        tester,
        gesture,
        from: from,
        to: from + const Offset(80, 10),
      );
      await gesture.up();
      await tester.pumpAndSettle();

      verifyNever(() => deps.books.changeStatus(any(), any()));
      expect(tester.getCenter(_deskCover('r1')), from);
    });

    testWidgets('a quick tap on a desk cover still opens the book', (
      tester,
    ) async {
      await pumpPile(tester, desk: [_book('r1', status: BookStatus.reading)]);

      await tester.tap(_deskCover('r1'));
      await tester.pumpAndSettle();

      expect(find.text('detail r1'), findsOneWidget);
    });

    testWidgets('screen readers can put a desk book back', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPile(tester, desk: [_book('r1', status: BookStatus.reading)]);

      tester.semantics.customAction(
        _nodeOf(tester, _deskCover('r1')),
        const CustomSemanticsAction(label: 'Put back on the pile'),
      );
      await tester.pumpAndSettle();

      verify(() => deps.books.changeStatus('r1', BookStatus.dong)).called(1);
      handle.dispose();
    });
  });

  group('from the desk up to the shelf', () {
    Future<void> finishOnDetail(WidgetTester tester) async {
      await tester.tap(_deskCover('r1'));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.text('detail r1')))
          .pop(_book('r1', status: BookStatus.finished));
    }

    bool shelfShown(WidgetTester tester) =>
        tester.element(find.byType(Desk)).read<PilesCubit>().state.shelfShown;

    testWidgets('a finished book flies to the shelf tab, then says so', (
      tester,
    ) async {
      await pumpPile(tester, desk: [_book('r1', status: BookStatus.reading)]);
      await finishOnDetail(tester);
      await tester.pump();
      for (var frame = 0; frame < 30; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(find.byType(ShelfFlightLayer), findsOneWidget);
      expect(find.text('Book r1 is on the shelf'), findsNothing);

      await tester.pumpAndSettle();

      expect(find.byType(ShelfFlightLayer), findsNothing);
      expect(find.text('Book r1 is on the shelf'), findsOneWidget);
      expect(shelfShown(tester), isFalse);

      await tester.tap(find.text('See shelf'));
      await tester.pumpAndSettle();

      expect(shelfShown(tester), isTrue);
    });

    testWidgets('under reduce motion the cover fades where it was', (
      tester,
    ) async {
      await pumpPile(
        tester,
        desk: [_book('r1', status: BookStatus.reading)],
        disableAnimations: true,
      );
      await finishOnDetail(tester);
      await tester.pump();
      for (var frame = 0; frame < 40; frame++) {
        if (find.byType(ShelfFlightLayer).evaluate().isNotEmpty) break;
        await tester.pump(const Duration(milliseconds: 16));
      }

      final layer = tester.widget<ShelfFlightLayer>(
        find.byType(ShelfFlightLayer),
      );
      expect(layer.calm, isTrue);
      expect(layer.to, layer.from);

      await tester.pumpAndSettle();
      expect(find.text('Book r1 is on the shelf'), findsOneWidget);
    });

    testWidgets('the toast leaves on its own after four seconds', (
      tester,
    ) async {
      await pumpPile(
        tester,
        desk: [_book('r1', status: BookStatus.reading)],
        disableAnimations: true,
      );
      await finishOnDetail(tester);
      await tester.pumpAndSettle();
      expect(find.text('Book r1 is on the shelf'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      expect(find.text('Book r1 is on the shelf'), findsNothing);
    });

    testWidgets('a book that leaves the detail still reading stays put', (
      tester,
    ) async {
      await pumpPile(tester, desk: [_book('r1', status: BookStatus.reading)]);
      await tester.tap(_deskCover('r1'));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.text('detail r1'))).pop();
      await tester.pumpAndSettle();

      expect(find.byType(ShelfFlightLayer), findsNothing);
      expect(find.textContaining('is on the shelf'), findsNothing);
    });
  });
}
