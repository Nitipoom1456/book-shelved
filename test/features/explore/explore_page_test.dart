import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/catalog/book_catalog.dart';
import 'package:book_shelved/core/data/catalog/catalog_book.dart';
import 'package:book_shelved/core/data/explore/explore_genre.dart';
import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/add_book/add_book_state.dart';
import 'package:book_shelved/features/add_book/widgets/duplicate_sheet.dart';
import 'package:book_shelved/features/explore/explore_page.dart';
import 'package:book_shelved/features/explore/explore_visit.dart';
import 'package:book_shelved/features/explore/widgets/explore_actions.dart';
import 'package:book_shelved/features/explore/widgets/explore_details_sheet.dart';
import 'package:book_shelved/features/explore/widgets/explore_end.dart';
import 'package:book_shelved/features/explore/widgets/explore_entry.dart';
import 'package:book_shelved/features/explore/widgets/explore_stack.dart';
import 'package:book_shelved/features/explore/widgets/genre_picker.dart';
import 'package:book_shelved/features/explore/widgets/undo_toast.dart';
import 'package:book_shelved/features/paywall/paywall_page.dart';
import 'package:book_shelved/features/piles/piles_cubit.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

const _phone = Size(390, 844);

CatalogBook _book(int i) => CatalogBook(
  title: 'Book $i',
  authors: ['Author $i'],
  isbn: '978${i.toString().padLeft(10, '0')}',
  googleBooksId: 'vol$i',
  pageCount: 200 + i,
  publishedYear: 2000 + i,
);

void main() {
  late AppDependencies dependencies;
  late List<String> haptics;

  setUp(() {
    rootBundle.clear();
    haptics = [];
    dependencies = AppDependencies();
    dependencies.explore.picked = {
      ExploreGenre.history,
      ExploreGenre.travel,
      ExploreGenre.food,
    };
    when(dependencies.piles.watchPiles)
        .thenAnswer((_) => Stream.value([mainPile, wishlistPile]));
    when(() => dependencies.catalog.browse(any()))
        .thenAnswer((_) async => [for (var i = 0; i < 30; i++) _book(i)]);
    when(() => dependencies.books.undoAdd(any())).thenAnswer((_) async {});
  });

  void sized(WidgetTester tester, Size size) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add('${call.arguments}'.split('.').last);
        }
        return null;
      },
    );
  }

  Future<ExploreVisit> pumpExplore(
    WidgetTester tester, {
    Size size = _phone,
    Locale locale = const Locale('en'),
    double textScale = 1,
    bool reduceMotion = false,
    Brightness brightness = Brightness.light,
  }) async {
    sized(tester, size);
    final visit = ExploreVisit(Pile.defaultWishId);
    final router = GoRouter(
      initialLocation: '/explore',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('the pile')),
          routes: [
            GoRoute(
              path: 'explore',
              builder: (_, _) => ExplorePage(visit: visit),
            ),
            GoRoute(path: 'paywall', builder: (_, _) => const PaywallPage()),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: dependencies.providers,
        child: MaterialApp.router(
          routerConfig: router,
          locale: locale,
          theme: AppTheme.paper.data(brightness),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: reduceMotion,
            ),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return visit;
  }

  String topTitle(WidgetTester tester) =>
      tester.widget<ExploreStack>(find.byType(ExploreStack)).top!.book.title;

  Finder button(SwipeDirection direction) =>
      find.byKey(ExploreActions.keyOf(direction));

  Future<void> dragTop(WidgetTester tester, Offset by) async {
    await tester.timedDrag(
      find.byKey(ExploreStack.topKey),
      by,
      const Duration(milliseconds: 600),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 16),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 2),
    );
  }

  group('swiping a card', () {
    testWidgets('right wants it, left skips it, up has it', (tester) async {
      await pumpExplore(tester);

      await dragTop(tester, const Offset(220, 0));
      await dragTop(tester, const Offset(-220, 0));
      await dragTop(tester, const Offset(0, -220));

      expect(
        [for (final swipe in dependencies.explore.history) swipe.direction],
        [SwipeDirection.want, SwipeDirection.skip, SwipeDirection.have],
      );
      expect(find.text('9 of 12 left today'), findsOneWidget);
    });

    testWidgets('a short drag stamps nothing and goes home', (tester) async {
      await pumpExplore(tester);
      final before = tester.getCenter(find.byKey(ExploreStack.topKey));

      await dragTop(tester, const Offset(80, 0));

      expect(dependencies.explore.history, isEmpty);
      expect(haptics, isEmpty);
      expect(
        tester.getCenter(find.byKey(ExploreStack.topKey)),
        offsetMoreOrLessEquals(before, epsilon: 0.5),
      );
    });

    testWidgets('stamps with a light tap, leaves with a stronger one', (
      tester,
    ) async {
      await pumpExplore(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(ExploreStack.topKey)),
      );
      await gesture.moveBy(const Offset(30, 0));
      await gesture.moveBy(const Offset(200, 0));
      await tester.pump();

      expect(haptics, ['lightImpact']);
      expect(
        find.descendant(
          of: find.byKey(ExploreStack.topKey),
          matching: find.text('Want it'),
        ),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 1));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(haptics, ['lightImpact', 'heavyImpact']);
    });

    testWidgets('the buttons do the same', (tester) async {
      await pumpExplore(tester);

      await tester.tap(button(SwipeDirection.want));
      await tester.pumpAndSettle();
      await tester.tap(button(SwipeDirection.have));
      await tester.pumpAndSettle();

      expect(
        [for (final swipe in dependencies.explore.history) swipe.direction],
        [SwipeDirection.want, SwipeDirection.have],
      );
    });

    testWidgets('reduce motion fades the card where it is', (tester) async {
      await pumpExplore(tester, reduceMotion: true);
      final home = tester.getCenter(find.byKey(ExploreStack.topKey));
      final title = topTitle(tester);

      await tester.tap(button(SwipeDirection.skip));
      await tester.pump();
      await tester.pump(AppMotion.exploreReduced ~/ 2);

      final leaving = find.text(title).last;
      expect(tester.getCenter(leaving).dx, lessThan(home.dx));
      final opacity = tester.widget<Opacity>(
        find.ancestor(of: leaving, matching: find.byType(Opacity)).first,
      );
      expect(opacity.opacity, closeTo(0.5, 0.1));
      await tester.pumpAndSettle();
      expect(topTitle(tester), isNot(title));
    });

    testWidgets('screen readers get the swipes as actions', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpExplore(tester);

      final node = tester.getSemantics(
        find.bySemanticsLabel(RegExp('^${topTitle(tester)}, ')),
      );
      final ids = node.getSemanticsData().customSemanticsActionIds!;
      expect([
        for (final id in ids) CustomSemanticsAction.getAction(id)!.label,
      ], unorderedEquals(['Skip', 'Have it', 'Want it']));
      handle.dispose();
    });
  });

  testWidgets('undo brings the card back, silently', (tester) async {
    await pumpExplore(tester);
    final title = topTitle(tester);
    await tester.tap(button(SwipeDirection.want));
    await tester.pumpAndSettle();
    expect(find.text('$title is on Wishlist'), findsOneWidget);
    haptics.clear();

    await tester.tap(find.byKey(UndoToast.undoKey));
    await tester.pumpAndSettle();

    expect(topTitle(tester), title);
    expect(haptics, isEmpty);
    expect(find.text('12 of 12 left today'), findsOneWidget);
    verify(() => dependencies.books.undoAdd(any())).called(1);
  });

  testWidgets('the toast leaves after four seconds, undo stays', (
    tester,
  ) async {
    await pumpExplore(tester);
    await tester.tap(button(SwipeDirection.skip));
    await tester.pumpAndSettle();
    expect(find.byKey(UndoToast.undoKey), findsOneWidget);

    await tester.pump(AppMotion.exploreToast);
    await tester.pumpAndSettle();

    expect(find.byKey(UndoToast.undoKey), findsNothing);
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(dependencies.explore.history, isEmpty);
  });

  testWidgets('a tap opens the details, with the blurb looked up', (
    tester,
  ) async {
    when(() => dependencies.catalog.volume(any())).thenAnswer(
      (_) async => const CatalogBook(
        title: 'Book',
        description: 'A long walk.',
        publishedYear: 1999,
      ),
    );
    await pumpExplore(tester);

    await tester.tap(find.byKey(ExploreStack.topKey));
    await tester.pumpAndSettle();

    expect(find.text('A long walk.'), findsOneWidget);
    await tester.tap(
      find.byKey(ExploreDetailsSheet.keyOf(SwipeDirection.skip)),
    );
    await tester.pumpAndSettle();
    expect(dependencies.explore.history, hasLength(1));
  });

  testWidgets('a new user picks three genres first', (tester) async {
    dependencies.explore.picked = {};
    await pumpExplore(tester);
    FilledButton start() => tester.widget(find.byKey(GenrePicker.startKey));

    expect(start().onPressed, isNull);
    for (final genre in ['Fiction', 'Sci-fi', 'Psychology']) {
      await tester.tap(find.text(genre));
      await tester.pump();
    }
    expect(find.text('Start swiping · 3/3'), findsOneWidget);
    await tester.tap(find.byKey(GenrePicker.startKey));
    await tester.pumpAndSettle();

    expect(find.byType(ExploreStack), findsOneWidget);
    expect(dependencies.explore.picked, hasLength(3));
  });

  testWidgets('the limit is a card with the way to Lifetime', (tester) async {
    await pumpExplore(tester);
    for (var i = 0; i < 12; i++) {
      await tester.tap(button(SwipeDirection.skip));
      await tester.pumpAndSettle();
    }

    expect(find.text('12 more to swipe tomorrow'), findsOneWidget);
    expect(find.text('All 12 used today'), findsOneWidget);
    await tester.tap(find.byKey(ExploreEnd.upgradeKey));
    await tester.pumpAndSettle();
    expect(find.byType(PaywallPage), findsOneWidget);
  });

  testWidgets('offline says so and keeps dealing', (tester) async {
    when(() => dependencies.catalog.browse(any()))
        .thenThrow(const CatalogException('offline'));
    await pumpExplore(tester);

    expect(find.text('Offline · 12 saved cards left'), findsOneWidget);
    expect(find.byKey(ExploreStack.topKey), findsOneWidget);
  });

  group('a book they already have', () {
    final owned = storedBook(const NewBook(title: 'Book 0'), id: 'owned');

    setUp(
      () => when(
        () => dependencies.books.findDuplicate(
          isbn: any(named: 'isbn'),
          title: any(named: 'title'),
          authors: any(named: 'authors'),
        ),
      ).thenAnswer((_) async => owned),
    );

    testWidgets('cancel puts the card back', (tester) async {
      await pumpExplore(tester);
      final title = topTitle(tester);
      await tester.tap(button(SwipeDirection.want));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(DuplicateSheet.cancelKey));
      await tester.pumpAndSettle();

      expect(topTitle(tester), title);
      expect(find.text('12 of 12 left today'), findsOneWidget);
    });

    testWidgets('go to it leaves with the book', (tester) async {
      final visit = await pumpExplore(tester);
      await tester.tap(button(SwipeDirection.have));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(DuplicateSheet.mainKey));
      await tester.pumpAndSettle();

      expect(find.text('the pile'), findsOneWidget);
      expect(visit.result, (book: owned, outcome: AddBookOutcome.goTo));
    });
  });

  group('on the wish pile', () {
    Future<void> pumpApp(WidgetTester tester, List<Book> wishes) async {
      sized(tester, _phone);
      when(() => dependencies.books.watchPile(Pile.defaultWishId))
          .thenAnswer((_) => Stream.value(wishes));
      await tester.pumpWidget(App(repositories: dependencies.providers));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Wishlist'));
      await tester.pumpAndSettle();
    }

    testWidgets('an empty one invites, and the wished book lands on leaving', (
      tester,
    ) async {
      await pumpApp(tester, []);
      final piles = tester
          .element(find.byType(ExploreStartButton))
          .read<PilesCubit>();
      final landed = <Book?>[];
      final subscription = piles.stream.listen(
        (state) => landed.add(state.landing),
      );
      addTearDown(subscription.cancel);

      await tester.tap(find.byType(ExploreStartButton));
      await tester.pumpAndSettle();
      await tester.tap(button(SwipeDirection.want));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(ExplorePage), findsNothing);
      expect(landed.nonNulls.first.pileId, Pile.defaultWishId);
    });

    testWidgets('one with books has the pill beside the count', (tester) async {
      await pumpApp(tester, [
        storedBook(const NewBook(title: 'Wished', pileId: Pile.defaultWishId)),
      ]);

      expect(find.byType(ExploreStartButton), findsNothing);
      expect(
        tester.getSemantics(find.text('Find new books')).rect.size,
        tester.getSize(find.byType(ExplorePill)),
      );
      await tester.tap(find.byType(ExplorePill));
      await tester.pumpAndSettle();
      expect(find.byType(ExplorePage), findsOneWidget);
    });
  });

  for (final (name, size, scale) in [
    ('a small phone', const Size(320, 568), 1.0),
    ('large text', _phone, 2.0),
    ('large text on a small phone', const Size(320, 568), 2.0),
    ('landscape', const Size(844, 390), 1.0),
    ('landscape with large text', const Size(844, 390), 2.0),
    ('a tablet', const Size(1024, 1366), 1.0),
  ]) {
    testWidgets('fits $name, in Thai, up to the limit', (tester) async {
      dependencies.explore.picked = {};
      await pumpExplore(
        tester,
        size: size,
        textScale: scale,
        locale: const Locale('th'),
      );
      for (final genre in ['นิยาย', 'แฟนตาซี', 'สืบสวน']) {
        await tester.ensureVisible(find.text(genre));
        await tester.tap(find.text(genre));
        await tester.pump();
      }
      await tester.tap(find.byKey(GenrePicker.startKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ExploreStack.topKey));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ExploreDetailsSheet.keyOf(SwipeDirection.want)),
      );
      await tester.pumpAndSettle();
      for (var i = 0; i < 11; i++) {
        await tester.tap(button(SwipeDirection.skip));
        await tester.pumpAndSettle();
      }

      expect(find.byKey(ExploreEnd.upgradeKey), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
