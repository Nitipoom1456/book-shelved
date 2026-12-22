import 'dart:async';
import 'dart:ui' as ui;

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/wrapped/widgets/wrapped_slide_view.dart';
import 'package:book_shelved/features/wrapped/wrapped_archive_page.dart';
import 'package:book_shelved/features/wrapped/wrapped_page.dart';
import 'package:book_shelved/features/wrapped/wrapped_season.dart';
import 'package:book_shelved/features/wrapped/wrapped_stats.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'wrapped_stats_test.dart' show wrappedBook;

void main() {
  late AppDependencies deps;

  final year = [
    wrappedBook(
      added: DateTime(2026, 2),
      title: 'Klara and the Sun',
      authors: const ['Kazuo Ishiguro'],
      bought: DateTime(2026, 2),
      price: 450,
    ),
    wrappedBook(added: DateTime(2026, 3), bought: DateTime(2026, 3), price: 99),
    wrappedBook(
      added: DateTime(2025, 6),
      title: 'Kitchen',
      authors: const ['Banana Yoshimoto'],
      status: BookStatus.finished,
      started: DateTime(2026, 4),
      finished: DateTime(2026, 5, 4),
    ),
  ];

  setUp(() {
    deps = AppDependencies();
    when(() => deps.books.booksWithStatus(any())).thenAnswer((_) async => year);
  });

  Future<void> pumpWrapped(
    WidgetTester tester, {
    String at = '/wrapped/2026',
    Locale locale = const Locale('en'),
  }) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: Text('pile')),
          routes: [
            GoRoute(
              path: 'wrapped',
              builder: (context, state) => const WrappedArchivePage(),
              routes: [
                GoRoute(
                  path: ':year',
                  builder: (context, state) => WrappedPage(
                    year: int.parse(state.pathParameters['year']!),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: deps.providers,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    unawaited(router.push(at));
    await frames(tester, AppMotion.slow);
  }

  testWidgets('plays the year slide by slide on its own', (tester) async {
    await pumpWrapped(tester);

    expect(find.text('Still in the pile'), findsOneWidget);
    expect(find.text('Wrapped 2026'), findsOneWidget);

    await frames(tester, AppMotion.wrappedSlide);

    expect(find.text('Money in the pile'), findsOneWidget);
  });

  testWidgets('the big number counts up to its value', (tester) async {
    await pumpWrapped(tester);

    expect(find.bySemanticsLabel('2'), findsOneWidget);
    await frames(tester, AppMotion.wrappedCount);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('tap the right side for next, the left for back', (tester) async {
    await pumpWrapped(tester);
    final size = tester.view.physicalSize / tester.view.devicePixelRatio;

    await tester.tapAt(Offset(size.width * 0.8, size.height / 2));
    await frames(tester, AppMotion.wrappedReduced);
    expect(find.text('Money in the pile'), findsOneWidget);

    await tester.tapAt(Offset(size.width * 0.1, size.height / 2));
    await frames(tester, AppMotion.wrappedReduced);
    expect(find.text('Still in the pile'), findsOneWidget);
  });

  testWidgets('holding the slide pauses it', (tester) async {
    await pumpWrapped(tester);
    final size = tester.view.physicalSize / tester.view.devicePixelRatio;

    final hold = await tester.startGesture(
      Offset(size.width / 2, size.height / 2),
    );
    await frames(tester, AppMotion.wrappedSlide * 2);
    expect(find.text('Still in the pile'), findsOneWidget);

    await hold.up();
    await frames(tester, AppMotion.wrappedReduced);
    expect(find.text('Still in the pile'), findsOneWidget);
  });

  testWidgets('the slide waits while something covers the app', (tester) async {
    await pumpWrapped(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await frames(tester, AppMotion.wrappedSlide * 2);
    expect(find.text('Still in the pile'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await frames(tester, AppMotion.wrappedSlide);
    expect(find.text('Money in the pile'), findsOneWidget);
  });

  testWidgets('with reduce motion the slides wait for a tap', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpWrapped(tester);

    expect(find.text('2'), findsOneWidget);
    await frames(tester, AppMotion.wrappedSlide * 2);

    expect(find.text('Still in the pile'), findsOneWidget);
  });

  testWidgets('screen readers get next and previous buttons', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpWrapped(tester);

    tester.semantics.tap(find.semantics.byLabel('Next slide'));
    await frames(tester, AppMotion.wrappedReduced);

    expect(find.text('Money in the pile'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('Share sends the slide as a 1080 × 1920 image', (tester) async {
    await pumpWrapped(tester);

    await tester.runAsync(() async {
      await tester.tap(find.text('Share'));
      for (var i = 0; i < 50 && deps.share.shared.isEmpty; i++) {
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });

    final shared = deps.share.shared.single;
    expect(shared.name, 'gong-book-wrapped-2026-1.png');
    expect(shared.origin, isNotNull);
    final size = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(shared.png);
      final frame = await codec.getNextFrame();
      final size = Size(
        frame.image.width.toDouble(),
        frame.image.height.toDouble(),
      );
      frame.image.dispose();
      codec.dispose();
      return size;
    });
    expect(size, const Size(1080, 1920));
    await frames(tester, AppMotion.wrappedReduced);
    expect(find.text('Gong Book · Wrapped 2026'), findsNothing);
  });

  testWidgets('a failed share says so', (tester) async {
    deps.share.error = Exception('no share sheet');
    await pumpWrapped(tester);

    await tester.runAsync(() async {
      await tester.tap(find.text('Share'));
      for (var i = 0; i < 50; i++) {
        await tester.pump();
        if (find.byType(SnackBar).evaluate().isNotEmpty) break;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });

    expect(find.text("Couldn't make the image. Try again."), findsOneWidget);
  });

  testWidgets('Close goes back to the pile', (tester) async {
    await pumpWrapped(tester);

    await tester.tap(find.byTooltip('Close'));
    await frames(tester, AppMotion.slow);

    expect(find.text('pile'), findsOneWidget);
  });

  testWidgets('swiping down closes', (tester) async {
    await pumpWrapped(tester);

    await tester.fling(
      find.text('Still in the pile'),
      const Offset(0, 400),
      2000,
    );
    await frames(tester, AppMotion.slow);

    expect(find.text('pile'), findsOneWidget);
  });

  testWidgets('an empty year says so and has no Share', (tester) async {
    when(() => deps.books.booksWithStatus(any())).thenAnswer((_) async => []);
    await pumpWrapped(tester);

    expect(find.text('Nothing to wrap yet'), findsOneWidget);
    expect(find.text('Share'), findsNothing);

    await tester.tap(find.text('Back to the pile'));
    await frames(tester, AppMotion.slow);
    expect(find.text('pile'), findsOneWidget);
  });

  testWidgets('every slide fits large Thai text', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844) * 3
      ..devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpWrapped(tester, locale: const Locale('th'));

    for (var slide = 0; slide < 8; slide++) {
      expect(tester.takeException(), isNull, reason: 'slide $slide');
      await tester.tapAt(const Offset(350, 422));
      await frames(tester, WrappedEntrance.duration);
    }
    expect(find.text('ปีนี้'), findsOneWidget);
  });

  for (final (centimeters, number, line) in [
    (46.0, '46 cm', 'tall. About the height of a sitting cat.'),
    (250.0, '2.5 m', 'tall. About the height of a door.'),
    (1200.0, '12.0 m', 'tall. About 2 giraffes.'),
    (20.0, '20 cm', 'tall. Not yet up to a sitting cat.'),
  ]) {
    testWidgets('a $number pile reads "$line"', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: WrappedSlideBody(
                slide: PileHeightSlide(centimeters: centimeters),
                ink: Colors.black,
              ),
            ),
          ),
        ),
      );

      expect(find.text(number), findsOneWidget);
      expect(find.text(line), findsOneWidget);
    });
  }

  Future<void> pumpBody(WidgetTester tester, WrappedSlide slide) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: WrappedSlideBody(slide: slide, ink: Colors.black),
            ),
          ),
        ),
      );

  testWidgets('two tied authors show both names', (tester) async {
    await pumpBody(
      tester,
      const TopAuthorSlide(authors: ['Ann Leckie', 'Ted Chiang'], books: 2),
    );

    expect(find.text('The author you finished most'), findsOneWidget);
    expect(find.text('Ann Leckie and Ted Chiang'), findsOneWidget);
    expect(find.text('books finished each.'), findsOneWidget);
  });

  testWidgets('three tied authors show only how many', (tester) async {
    await pumpBody(
      tester,
      const TopAuthorSlide(authors: ['A', 'B', 'C'], books: 2),
    );

    expect(find.text('The authors you finished most'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('authors tied at 2 books each.'), findsOneWidget);
    expect(find.text('A'), findsNothing);
  });

  group('archive', () {
    testWidgets('lists past years with data, newest first', (tester) async {
      await pumpWrapped(tester, at: '/wrapped');

      expect(find.text('2026'), findsNothing);
      expect(find.text('2025'), findsOneWidget);
      expect(find.text('0 finished · 1 added'), findsOneWidget);
      expect(
        find.text('Years with no books added or finished are left out.'),
        findsOneWidget,
      );

      await tester.tap(find.text('2025'));
      await frames(tester, AppMotion.slow);
      expect(find.text('Wrapped 2025'), findsOneWidget);
    });

    testWidgets('this year shows in December with a New badge', (tester) async {
      deps.season = WrappedSeason(now: () => DateTime(2026, 12, 22));
      await pumpWrapped(tester, at: '/wrapped');

      expect(find.text('2026'), findsOneWidget);
      expect(find.text('New'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('2026')).dy,
        lessThan(tester.getTopLeft(find.text('2025')).dy),
      );
    });
  });
}

Future<void> frames(WidgetTester tester, Duration total) async {
  const frame = Duration(milliseconds: 16);
  for (var elapsed = Duration.zero; elapsed < total; elapsed += frame) {
    await tester.pump(frame);
  }
  await tester.pump(frame);
}
