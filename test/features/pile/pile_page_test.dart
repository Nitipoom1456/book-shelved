import 'dart:async';
import 'dart:math' as math;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/glass/glass_surface.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/spine/spine_rest_pose.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/design_system/tokens/app_sizes.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/add_book_state.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:book_shelved/features/pile/widgets/desk.dart';
import 'package:book_shelved/features/pile/widgets/focus_label.dart';
import 'package:book_shelved/features/pile/widgets/pile_add_button.dart';
import 'package:book_shelved/features/pile/widgets/pile_spine.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

const _phone = Size(393, 852);

Book _book(
  String id, {
  String? title,
  List<String> authors = const ['Someone'],
  BookStatus status = BookStatus.dong,
  int? pageCount = 300,
  String? coverUrl,
  DateTime? purchasedAt,
}) => Book(
  id: id,
  title: title ?? 'Book $id',
  authors: authors,
  status: status,
  pileId: Pile.defaultId,
  addedAt: DateTime.utc(2026, 12, 10),
  pageCount: pageCount,
  coverUrl: coverUrl,
  purchasedAt: purchasedAt,
);

List<Book> _books(int count, {String? coverUrl}) => [
  for (var i = 0; i < count; i++) _book('b$i', coverUrl: coverUrl),
];

Finder _spineOf(String id) => find.byWidgetPredicate(
  (widget) => widget is BookSpine && widget.book.id == id,
);

void main() {
  late AppDependencies deps;
  late StreamController<List<Book>> pile;
  late StreamController<List<Book>> desk;

  setUp(() {
    deps = AppDependencies()
      ..entitlements.setForDevelopment(Entitlement.lifetime);
    pile = StreamController<List<Book>>.broadcast();
    desk = StreamController<List<Book>>.broadcast();
    when(() => deps.books.watchPile(any())).thenAnswer((_) => pile.stream);
    when(deps.books.watchDesk).thenAnswer((_) => desk.stream);
  });

  tearDown(() async {
    await pile.close();
    await desk.close();
  });

  Future<void> pumpPile(
    WidgetTester tester, {
    List<Book> books = const [],
    List<Book> reading = const [],
    Locale locale = const Locale('en'),
    bool disableAnimations = false,
    Book? added,
  }) async {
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
            GoRoute(
              path: 'add',
              builder: (context, state) => TextButton(
                onPressed: () => context.pop(switch (added) {
                  final book? => (book: book, outcome: AddBookOutcome.added),
                  null => null,
                }),
                child: const Text('add sheet'),
              ),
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
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    pile.add(books);
    desk.add(reading);
    await tester.pumpAndSettle();
  }

  ScrollPosition pileScroll(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byKey(PileView.scrollKey),
          matching: find.byType(Scrollable),
        ),
      )
      .position;

  late List<Object?> haptics;
  void recordHaptics(WidgetTester tester) {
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
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  group('wobble', () {
    double swayOf(WidgetTester tester, String id) =>
        tester.getCenter(_spineOf(id)).dx -
        tester.getCenter(find.byKey(PileView.scrollKey)).dx -
        SpineRestPose.of(id).offsetX;

    Future<TestGesture> swipeAcross(WidgetTester tester, double dx) async {
      final gesture = await tester.startGesture(
        tester.getCenter(_spineOf('b1')),
      );
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(Offset(dx / 10, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      return gesture;
    }

    testWidgets('a horizontal swipe sways the pile toward the finger', (
      tester,
    ) async {
      await pumpPile(tester, books: _books(3));

      final gesture = await swipeAcross(tester, 120);
      await tester.pump(const Duration(milliseconds: 200));

      expect(swayOf(tester, 'b0'), greaterThan(1));
      expect(swayOf(tester, 'b2'), greaterThan(0));
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('higher spines sway more than lower ones', (tester) async {
      await pumpPile(tester, books: _books(3));

      final gesture = await swipeAcross(tester, 120);
      await tester.pump(const Duration(milliseconds: 200));

      expect(swayOf(tester, 'b0'), greaterThan(swayOf(tester, 'b1')));
      expect(swayOf(tester, 'b1'), greaterThan(swayOf(tester, 'b2')));
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets("settles back to each spine's rest pose", (tester) async {
      await pumpPile(tester, books: _books(3));

      final gesture = await swipeAcross(tester, -160);
      await gesture.up();
      await tester.pumpAndSettle();

      for (final id in ['b0', 'b1', 'b2']) {
        expect(swayOf(tester, id), closeTo(0, 0.01));
      }
    });

    testWidgets('a vertical drag still scrolls and does not sway', (
      tester,
    ) async {
      await pumpPile(tester, books: _books(100));
      final before = pileScroll(tester).pixels;

      await tester.drag(find.byKey(PileView.scrollKey), const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 100));

      expect(pileScroll(tester).pixels, greaterThan(before));
      final visible = tester
          .widgetList<BookSpine>(find.byType(BookSpine))
          .map((spine) => spine.book.id)
          .first;
      expect(swayOf(tester, visible), closeTo(0, 0.01));
      await tester.pumpAndSettle();
    });

    testWidgets('a tap still opens the book', (tester) async {
      await pumpPile(tester, books: _books(3));

      await tester.tap(_spineOf('b2'));
      await tester.pumpAndSettle();

      expect(find.text('detail b2'), findsOneWidget);
    });

    testWidgets('stays still with reduce motion', (tester) async {
      await pumpPile(tester, books: _books(3), disableAnimations: true);

      final gesture = await swipeAcross(tester, 120);
      await tester.pump(const Duration(milliseconds: 200));

      expect(swayOf(tester, 'b0'), closeTo(0, 0.01));
      await gesture.up();
      await tester.pumpAndSettle();
    });
  });

  group('pile', () {
    testWidgets('stacks the newest book on top', (tester) async {
      await pumpPile(tester, books: _books(3));

      final top = tester.getCenter(_spineOf('b0')).dy;
      final middle = tester.getCenter(_spineOf('b1')).dy;
      final bottom = tester.getCenter(_spineOf('b2')).dy;
      expect(top, lessThan(middle));
      expect(middle, lessThan(bottom));
    });

    testWidgets('a short pile rests on the floor, not under the desk', (
      tester,
    ) async {
      await pumpPile(tester, books: _books(3));

      final floor = tester.getRect(find.byKey(PileView.floorKey));
      final oldest = tester.getRect(_spineOf('b2'));
      final scroll = tester.getRect(find.byKey(PileView.scrollKey));
      expect(floor.bottom, lessThan(scroll.bottom));
      expect(oldest.bottom, closeTo(floor.top, 4));
      expect(oldest.top, greaterThan(scroll.center.dy));
    });

    testWidgets('each spine sits at its own stable rest pose', (tester) async {
      await pumpPile(tester, books: _books(3));

      final screenCenter = tester.getCenter(find.byKey(PileView.scrollKey)).dx;
      for (final id in ['b0', 'b1', 'b2']) {
        expect(
          tester.getCenter(_spineOf(id)).dx - screenCenter,
          closeTo(SpineRestPose.of(id).offsetX, 0.01),
        );
      }
    });

    testWidgets('the camera starts at the top of a tall pile', (tester) async {
      await pumpPile(tester, books: _books(100));

      final scroll = tester.getRect(find.byKey(PileView.scrollKey));
      final top = tester.getRect(_spineOf('b0')).top - scroll.top;
      expect(pileScroll(tester).maxScrollExtent, greaterThan(0));
      expect(top, greaterThan(0));
      expect(top, lessThan(scroll.height / 4));
      expect(_spineOf('b99').hitTestable(), findsNothing);
    });

    testWidgets('builds only the spines near the screen', (tester) async {
      await pumpPile(tester, books: _books(100));

      final built = find.byType(BookSpine, skipOffstage: false);
      expect(built.evaluate().length, lessThan(40));

      pileScroll(tester).jumpTo(pileScroll(tester).maxScrollExtent);
      await tester.pumpAndSettle();

      expect(_spineOf('b99'), findsOneWidget);
      expect(_spineOf('b0'), findsNothing);
      expect(built.evaluate().length, lessThan(40));
    });

    testWidgets('scrolls 100 books end to end without errors', (tester) async {
      await pumpPile(tester, books: _books(100));

      await tester.fling(
        find.byKey(PileView.scrollKey),
        const Offset(0, -6000),
        4000,
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(pileScroll(tester).pixels, pileScroll(tester).maxScrollExtent);
    });

    testWidgets('asks for spine colors only for spines that were built', (
      tester,
    ) async {
      await pumpPile(tester, books: _books(100, coverUrl: 'https://c/x.jpg'));

      final asked = verify(
        () => deps.spineColors.ensureSpineColor(captureAny()),
      ).captured.cast<Book>();
      expect(asked.map((b) => b.id), contains('b0'));
      expect(asked.length, lessThan(40));
    });

    testWidgets('follows the repository when a book is added', (tester) async {
      await pumpPile(tester, books: _books(2));

      pile.add([_book('new'), ..._books(2)]);
      await tester.pumpAndSettle();

      expect(
        tester.getCenter(_spineOf('new')).dy,
        lessThan(tester.getCenter(_spineOf('b0')).dy),
      );
    });

    testWidgets('a spine looks as old as its book has been waiting', (
      tester,
    ) async {
      await pumpPile(
        tester,
        books: [
          _book('fresh', purchasedAt: DateTime.now()),
          _book('ancient', purchasedAt: DateTime.utc(2000)),
        ],
      );

      expect(tester.widget<BookSpine>(_spineOf('fresh')).age, 0);
      expect(tester.widget<BookSpine>(_spineOf('ancient')).age, 1);
    });

    testWidgets('tapping a spine opens its detail page', (tester) async {
      await pumpPile(tester, books: _books(3));

      await tester.tap(_spineOf('b1'));
      await tester.pumpAndSettle();

      expect(find.text('detail b1'), findsOneWidget);
    });

    testWidgets('a spine is a button named after the book', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPile(tester, books: [_book('a', title: 'Dune')]);

      expect(
        tester.getSemantics(_spineOf('a')),
        matchesSemantics(
          label: 'Dune, Someone',
          isButton: true,
          isImage: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('shows the empty state when there is nothing to read', (
      tester,
    ) async {
      await pumpPile(tester);

      expect(find.text('Zero books waiting. Impressive.'), findsOneWidget);
      expect(find.text("Or you just haven't added them yet."), findsOneWidget);
      expect(find.byType(PileView), findsNothing);
    });

    testWidgets('shows a message when the pile cannot be loaded', (
      tester,
    ) async {
      await pumpPile(tester);

      pile.addError(StateError('db closed'));
      await tester.pumpAndSettle();

      expect(find.text("Couldn't load your pile."), findsOneWidget);
    });
  });

  group('focus line', () {
    const selection = 'HapticFeedbackType.selectionClick';

    Finder label() => find.descendant(
      of: find.byType(FocusLabel),
      matching: find.byType(GlassSurface),
    );

    Finder labelText(String text) =>
        find.descendant(of: find.byType(FocusLabel), matching: find.text(text));

    Finder labelMatching(Pattern pattern) => find.descendant(
      of: find.byType(FocusLabel),
      matching: find.textContaining(pattern),
    );

    String spineOnLine(WidgetTester tester) {
      final line = tester.getRect(find.byKey(PileView.scrollKey)).center.dy;
      final spines = find
          .byType(BookSpine)
          .evaluate()
          .map((element) => (element.widget as BookSpine).book.id);
      return spines.reduce(
        (a, b) =>
            (tester.getCenter(_spineOf(a)).dy - line).abs() <=
                (tester.getCenter(_spineOf(b)).dy - line).abs()
            ? a
            : b,
      );
    }

    double growthOf(WidgetTester tester, String id) =>
        tester.getRect(_spineOf(id)).width / tester.getSize(_spineOf(id)).width;

    Future<void> scrollBy(WidgetTester tester, double pixels) async {
      final position = pileScroll(tester);
      position.jumpTo(position.pixels + pixels);
      await tester.pumpAndSettle();
    }

    testWidgets('labels the spine on the line with title, author and days', (
      tester,
    ) async {
      await pumpPile(tester, books: _books(100));

      final id = spineOnLine(tester);
      expect(label(), findsOneWidget);
      expect(labelText('Book $id'), findsOneWidget);
      expect(
        labelMatching(
          RegExp(r'^(\d+ days? in the pile|New to the pile) · Someone$'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a long author never hides how long the book waited', (
      tester,
    ) async {
      await pumpPile(
        tester,
        books: [
          _book(
            'long',
            authors: const [
              'Somebody With A Remarkably Long Name, And Friends',
            ],
            purchasedAt: DateTime.utc(2024, 2, 3),
          ),
        ],
      );

      final details = labelMatching(
        RegExp(r'^\d+ days in the pile · Somebody With A Remarkably Long'),
      );
      expect(details, findsOneWidget);
      expect(tester.widget<Text>(details).maxLines, 1);
      expect(tester.widget<Text>(details).overflow, TextOverflow.ellipsis);
    });

    testWidgets('grows the focused spine and only that one', (tester) async {
      await pumpPile(tester, books: _books(100));

      final id = spineOnLine(tester);
      final neighbor = 'b${int.parse(id.substring(1)) + 1}';
      expect(growthOf(tester, id), closeTo(AppMotion.focusScale, 0.01));
      expect(growthOf(tester, neighbor), closeTo(1, 0.01));
    });

    testWidgets('hands the label to the next spine with a selection tick', (
      tester,
    ) async {
      recordHaptics(tester);
      await pumpPile(tester, books: _books(100));
      final before = spineOnLine(tester);

      await scrollBy(tester, 40);

      final after = spineOnLine(tester);
      expect(after, isNot(before));
      expect(labelText('Book $after'), findsOneWidget);
      expect(labelText('Book $before'), findsNothing);
      expect(growthOf(tester, after), closeTo(AppMotion.focusScale, 0.01));
      expect(growthOf(tester, before), closeTo(1, 0.01));
      expect(haptics, [selection]);
    });

    testWidgets('ticks at most once per 60 ms', (tester) async {
      recordHaptics(tester);
      await pumpPile(tester, books: _books(100));
      final position = pileScroll(tester);

      for (var i = 1; i <= 5; i++) {
        position.jumpTo(position.pixels + 40);
      }
      await tester.pump(const Duration(milliseconds: 16));
      expect(haptics, [selection]);

      await tester.pump(AppMotion.focusHapticInterval);
      position.jumpTo(position.pixels + 40);
      expect(haptics, [selection, selection]);
      await tester.pumpAndSettle();
    });

    testWidgets('keeps the label when the line barely moves', (tester) async {
      recordHaptics(tester);
      await pumpPile(tester, books: _books(100));
      final before = spineOnLine(tester);
      final line = tester.getRect(find.byKey(PileView.scrollKey)).center.dy;
      final spine = tester.getRect(
        find.ancestor(of: _spineOf(before), matching: find.byType(PileSpine)),
      );
      final pastEdge = spine.bottom - line + AppMotion.focusHysteresis / 2;

      await scrollBy(tester, pastEdge);

      expect(labelText('Book $before'), findsOneWidget);
      expect(haptics, isEmpty);
    });

    testWidgets('can reach the top and the bottom spine of a tall pile', (
      tester,
    ) async {
      await pumpPile(tester, books: _books(100));
      final position = pileScroll(tester)..jumpTo(0);
      await tester.pumpAndSettle();
      expect(labelText('Book b0'), findsOneWidget);

      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(labelText('Book b99'), findsOneWidget);
    });

    testWidgets('labels the top spine of a short pile', (tester) async {
      await pumpPile(tester, books: _books(3));

      expect(labelText('Book b0'), findsOneWidget);
    });

    testWidgets('labels a single book', (tester) async {
      await pumpPile(tester, books: _books(1));

      expect(labelText('Book b0'), findsOneWidget);
    });

    testWidgets('wraps a long Thai title to two lines, then an ellipsis', (
      tester,
    ) async {
      const title =
          'ความสุขของกะทิ ฉบับพิมพ์ครั้งพิเศษที่มีชื่อยาวมากจนต้องตัดบรรทัด '
          'เพราะไม่พอดีกับป้ายชื่อที่ลอยอยู่ข้างสันหนังสือเล่มนี้แน่นอน';
      await pumpPile(tester, books: [_book('thai', title: title)]);

      final text = labelText(title);
      expect(tester.widget<Text>(text).maxLines, 2);
      expect(
        tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
        true,
      );
      expect(
        tester.getSize(label()).width,
        lessThanOrEqualTo(AppSizes.focusLabelMaxWidth),
      );
    });

    testWidgets('is one label for the whole pile, hidden from screen readers', (
      tester,
    ) async {
      await pumpPile(tester, books: _books(100));

      expect(find.byType(FocusLabel), findsOneWidget);
      expect(label(), findsOneWidget);
      expect(
        find.ancestor(of: label(), matching: find.byType(ExcludeSemantics)),
        findsWidgets,
      );
    });

    testWidgets('with reduce motion the label shows but nothing grows', (
      tester,
    ) async {
      await pumpPile(tester, books: _books(100), disableAnimations: true);

      final id = spineOnLine(tester);
      expect(labelText('Book $id'), findsOneWidget);
      expect(growthOf(tester, id), closeTo(1, 0.01));
    });

    testWidgets('speaks Thai', (tester) async {
      await pumpPile(
        tester,
        books: [_book('b0', purchasedAt: DateTime.utc(2026, 12, 2))],
        locale: const Locale('th'),
      );

      expect(labelMatching(RegExp(r'^ดอง \d+ วัน · Someone$')), findsOneWidget);
    });
  });

  group('height counter', () {
    testWidgets('shows the pile height in meters from one meter', (
      tester,
    ) async {
      await pumpPile(tester, books: _books(100));

      expect(find.text('2.1 m tall'), findsOneWidget);
      expect(find.text('100 books waiting'), findsOneWidget);
    });

    testWidgets('shows centimeters for a small pile', (tester) async {
      await pumpPile(tester, books: _books(3));

      expect(find.text('6 cm tall'), findsOneWidget);
    });

    testWidgets('shows 0 cm when the pile is empty', (tester) async {
      await pumpPile(tester);

      expect(find.text('0 cm tall'), findsOneWidget);
      expect(find.text('Nothing waiting'), findsOneWidget);
    });

    testWidgets('rolls to the new height when the pile changes', (
      tester,
    ) async {
      await pumpPile(tester, books: _books(10));
      expect(find.text('21 cm tall'), findsOneWidget);

      pile.add(_books(20));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('42 cm tall'), findsNothing);

      await tester.pumpAndSettle();
      expect(find.text('42 cm tall'), findsOneWidget);
    });

    testWidgets('jumps straight to the new height with reduce motion', (
      tester,
    ) async {
      await pumpPile(tester, books: _books(10), disableAnimations: true);

      pile.add(_books(20));
      await tester.pump();
      await tester.pump();

      expect(find.text('42 cm tall'), findsOneWidget);
    });

    testWidgets('reads the final height to screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPile(tester, books: _books(10));

      expect(find.bySemanticsLabel('21 cm tall'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('speaks Thai', (tester) async {
      await pumpPile(tester, books: _books(100), locale: const Locale('th'));

      expect(find.text('สูง 2.1 ม.'), findsOneWidget);
      expect(find.text('ดองอยู่ 100 เล่ม'), findsOneWidget);
    });
  });

  group('desk', () {
    testWidgets('shows three empty slots and a hint when nothing is read', (
      tester,
    ) async {
      await pumpPile(tester, books: _books(3));

      expect(find.byKey(Desk.emptySlotKey), findsNWidgets(3));
      expect(
        find.text("Books you're reading sit here, up to 3 at a time."),
        findsOneWidget,
      );
    });

    testWidgets('shows the books being read and how full it is', (
      tester,
    ) async {
      await pumpPile(
        tester,
        books: _books(3),
        reading: [
          _book('r1', title: 'สี่แผ่นดิน', status: BookStatus.reading),
          _book('r2', title: 'Piranesi', status: BookStatus.reading),
        ],
      );

      expect(find.text('สี่แผ่นดิน'), findsOneWidget);
      expect(find.text('Piranesi'), findsOneWidget);
      expect(find.text('2 of 3'), findsOneWidget);
      expect(find.byKey(Desk.emptySlotKey), findsOneWidget);
      expect(
        find.text("Books you're reading sit here, up to 3 at a time."),
        findsNothing,
      );
    });

    testWidgets('stays at the top while the pile scrolls', (tester) async {
      await pumpPile(tester, books: _books(100));
      final before = tester.getRect(find.byType(Desk));

      pileScroll(tester).jumpTo(800);
      await tester.pumpAndSettle();

      expect(tester.getRect(find.byType(Desk)), before);
    });

    testWidgets('tapping a desk book opens its detail page', (tester) async {
      await pumpPile(
        tester,
        reading: [_book('r1', title: 'Piranesi', status: BookStatus.reading)],
      );

      await tester.tap(find.text('Piranesi'));
      await tester.pumpAndSettle();

      expect(find.text('detail r1'), findsOneWidget);
    });

    testWidgets('a desk book is a button named after the book', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPile(
        tester,
        reading: [_book('r1', title: 'Piranesi', status: BookStatus.reading)],
      );

      expect(find.bySemanticsLabel('Piranesi, Someone'), findsOneWidget);
      handle.dispose();
    });
  });

  group('a new book', () {
    const impact = 'HapticFeedbackType.heavyImpact';
    final thickness = SpineMetrics.thickness(_book('b'));
    final halfFall = AppMotion.landingFall ~/ 2;

    int impacts() => haptics.where((haptic) => haptic == impact).length;

    Future<void> addThroughSheet(WidgetTester tester, List<Book> after) async {
      await tester.tap(find.text('Pile it on'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('add sheet'));
      await tester.pumpAndSettle();
      pile.add(after);
      await tester.pump();
      await tester.pump();
      await tester.pump();
    }

    double opacityOf(WidgetTester tester, String id) => find
        .ancestor(of: _spineOf(id), matching: find.byType(Opacity))
        .evaluate()
        .map((element) => (element.widget as Opacity).opacity)
        .fold(1, (product, opacity) => product * opacity);

    testWidgets('falls from above onto the top with one medium haptic', (
      tester,
    ) async {
      await pumpPile(tester, books: _books(3), added: _book('new'));
      recordHaptics(tester);

      await addThroughSheet(tester, [_book('new'), ..._books(3)]);
      await tester.pump(halfFall);

      final top = tester.getRect(_spineOf('b0')).top;
      expect(tester.getRect(_spineOf('new')).bottom, lessThan(top));
      expect(impacts(), 0);

      await tester.pumpAndSettle();

      expect(impacts(), 1);
      expect(
        tester.getCenter(_spineOf('b0')).dy -
            tester.getCenter(_spineOf('new')).dy,
        closeTo(thickness, 0.5),
      );
    });

    testWidgets('opens a gap: books below stay put, books above rise', (
      tester,
    ) async {
      await pumpPile(tester, books: _books(3), added: _book('new'));
      final b0 = tester.getCenter(_spineOf('b0')).dy;
      final b1 = tester.getCenter(_spineOf('b1')).dy;
      final b2 = tester.getCenter(_spineOf('b2')).dy;

      await addThroughSheet(tester, [
        _book('b0'),
        _book('new'),
        _book('b1'),
        _book('b2'),
      ]);
      await tester.pump(halfFall);

      expect(tester.getCenter(_spineOf('b0')).dy, lessThan(b0 - 1));
      expect(tester.getCenter(_spineOf('b1')).dy, closeTo(b1, 0.5));
      expect(tester.getCenter(_spineOf('b2')).dy, closeTo(b2, 0.5));

      await tester.pumpAndSettle();

      expect(tester.getCenter(_spineOf('b0')).dy, closeTo(b0 - thickness, 1));
      expect(tester.getCenter(_spineOf('new')).dy, closeTo(b1 - thickness, 1));
      expect(tester.getCenter(_spineOf('b1')).dy, closeTo(b1, 0.5));
    });

    testWidgets('the camera brings an off-screen slot to the focus line', (
      tester,
    ) async {
      final books = _books(60);
      await pumpPile(tester, books: books, added: _book('new'));
      expect(_spineOf('b50'), findsNothing);

      await addThroughSheet(tester, [
        ...books.take(50),
        _book('new'),
        ...books.skip(50),
      ]);
      await tester.pumpAndSettle();

      final line = tester.getRect(find.byKey(PileView.scrollKey)).center.dy;
      expect(tester.getCenter(_spineOf('new')).dy, closeTo(line, thickness));
      expect(
        find.descendant(
          of: find.byType(FocusLabel),
          matching: find.text('Book new'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the pile sways on impact and settles back', (tester) async {
      await pumpPile(tester, books: _books(3), added: _book('new'));
      double swayOf(String id) =>
          tester.getCenter(_spineOf(id)).dx -
          tester.getCenter(find.byKey(PileView.scrollKey)).dx -
          SpineRestPose.of(id).offsetX;

      await addThroughSheet(tester, [_book('new'), ..._books(3)]);
      await tester.pump(AppMotion.landingFall);
      var widest = 0.0;
      for (var frame = 0; frame < 30; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        widest = math.max(widest, swayOf('b0').abs());
      }

      expect(widest, greaterThan(1));

      await tester.pumpAndSettle();

      expect(swayOf('b0'), closeTo(0, 0.05));
    });

    testWidgets('never falls again when the pile reloads', (tester) async {
      await pumpPile(tester, books: _books(3), added: _book('new'));
      recordHaptics(tester);
      await addThroughSheet(tester, [_book('new'), ..._books(3)]);
      await tester.pumpAndSettle();
      final landed = tester.getCenter(_spineOf('new'));

      pile.add([_book('new'), ..._books(3)]);
      await tester.pump();
      await tester.pump(halfFall);

      expect(tester.getCenter(_spineOf('new')), landed);
      expect(impacts(), 1);
    });

    testWidgets('closing the sheet without saving drops nothing', (
      tester,
    ) async {
      await pumpPile(tester, books: _books(3));
      recordHaptics(tester);

      await addThroughSheet(tester, [_book('elsewhere'), ..._books(3)]);

      expect(opacityOf(tester, 'elsewhere'), 1);
      await tester.pumpAndSettle();
      expect(impacts(), 0);
    });

    testWidgets('with reduce motion it fades in at its slot', (tester) async {
      await pumpPile(
        tester,
        books: _books(3),
        added: _book('new'),
        disableAnimations: true,
      );
      recordHaptics(tester);

      await addThroughSheet(tester, [_book('new'), ..._books(3)]);
      await tester.pump(AppMotion.landingReduced ~/ 2);

      final b0 = tester.getCenter(_spineOf('b0')).dy;
      final opacity = opacityOf(tester, 'new');
      expect(opacity, greaterThan(0));
      expect(opacity, lessThan(1));
      expect(
        b0 - tester.getCenter(_spineOf('new')).dy,
        closeTo(thickness, AppMotion.landingReducedShift),
      );

      await tester.pumpAndSettle();

      expect(opacityOf(tester, 'new'), 1);
      expect(impacts(), 1);
    });
  });

  testWidgets('the add button opens the add book sheet', (tester) async {
    await pumpPile(tester, books: _books(3));

    await tester.tap(find.text('Pile it on'));
    await tester.pumpAndSettle();

    expect(find.text('add sheet'), findsOneWidget);
  });

  testWidgets('the add button reads plainly to screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpPile(tester, books: _books(3));

    expect(
      tester.getSemantics(
        find.descendant(
          of: find.byType(PileAddButton),
          matching: find.byType(FilledButton),
        ),
      ),
      matchesSemantics(label: 'Add a book', isButton: true, hasTapAction: true),
    );
    expect(find.bySemanticsLabel('Pile it on'), findsNothing);
    handle.dispose();
  });

  testWidgets('the add button and empty pile speak Thai', (tester) async {
    await pumpPile(tester, locale: const Locale('th'));

    expect(find.text('ดองเพิ่ม'), findsOneWidget);
    expect(find.text('ไม่มีเล่มดองเลย เก่งมาก'), findsOneWidget);
    expect(find.text('หรือแค่ยังไม่ได้เพิ่มเข้ามา'), findsOneWidget);
  });
}
