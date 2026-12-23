import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/covers/book_cover.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/design_system/spine/spine_cover_shuttle.dart';
import 'package:book_shelved/core/design_system/spine/spine_metrics.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/routing/app_router.dart';
import 'package:book_shelved/features/book_detail/book_detail_page.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

const _phone = Size(393, 852);

final _dune = Book(
  id: 'dune',
  title: 'Dune',
  authors: const ['Frank Herbert'],
  status: BookStatus.dong,
  pileId: Pile.defaultId,
  addedAt: DateTime.now(),
  purchasedAt: DateTime.now().subtract(const Duration(days: 400)),
  pageCount: 412,
  spineColor: 0xFF3F4A6B,
);

final Duration _halfway = AppMotion.hero ~/ 2;

void main() {
  late AppDependencies deps;
  late StreamController<List<Book>> pile;

  setUp(() {
    deps = AppDependencies();
    pile = StreamController<List<Book>>.broadcast();
    when(() => deps.books.watchPile(any())).thenAnswer((_) => pile.stream);
    when(() => deps.books.watchBook('dune'))
        .thenAnswer((_) => Stream.value(_dune));
  });

  tearDown(() => pile.close());

  Future<void> pumpPile(
    WidgetTester tester, {
    bool disableAnimations = false,
  }) async {
    tester.view
      ..physicalSize = _phone * 3
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = createAppRouter();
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
    pile.add([_dune]);
    await tester.pumpAndSettle();
  }

  Finder spine() => find.byType(BookSpine);

  testWidgets('the spine morphs into the cover on the way in', (tester) async {
    await pumpPile(tester);
    final spineCenter = tester.getCenter(spine());

    await tester.tap(spine());
    await tester.pump();
    await tester.pump(_halfway);

    final shuttle = tester.widget<SpineCoverShuttle>(
      find.byType(SpineCoverShuttle),
    );
    expect(shuttle.book, _dune);
    expect(shuttle.age, greaterThan(0));
    expect(
      shuttle.spineSize,
      SpineMetrics.size(
        _dune,
        baseLength: SpineMetrics.baseLengthFor(_phone.width),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(SpineCoverShuttle), findsNothing);
    expect(find.byType(BookDetailPage), findsOneWidget);
    expect(
      tester.getCenter(find.byType(BookCover)).dy,
      lessThan(spineCenter.dy),
    );
  });

  testWidgets('flies with the emphasized duration and curve', (tester) async {
    await pumpPile(tester);

    await tester.tap(spine());
    await tester.pump();
    await tester.pump(_halfway);
    final shuttle = tester.widget<SpineCoverShuttle>(
      find.byType(SpineCoverShuttle),
    );
    expect(
      shuttle.animation.value,
      closeTo(AppMotion.heroCurve.transform(0.5), 0.01),
    );

    await tester.pump(
      AppMotion.hero - _halfway - const Duration(milliseconds: 20),
    );
    expect(find.byType(SpineCoverShuttle), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 40));
    expect(find.byType(SpineCoverShuttle), findsNothing);
  });

  testWidgets('the cover turns back into the spine on the way out', (
    tester,
  ) async {
    await pumpPile(tester);
    await tester.tap(spine());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(_halfway);

    expect(find.byType(SpineCoverShuttle), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.byType(BookDetailPage), findsNothing);
    expect(find.byType(PilePage), findsOneWidget);
    expect(spine(), findsOneWidget);
  });

  testWidgets('the pile stays in place under the detail page', (tester) async {
    await pumpPile(tester);
    final before = tester.getRect(find.byType(PilePage));

    await tester.tap(spine());
    await tester.pumpAndSettle();

    expect(find.byType(PilePage), findsOneWidget);
    expect(tester.getRect(find.byType(PilePage)), before);
  });

  testWidgets('with reduce motion the page only cross-fades', (tester) async {
    await pumpPile(tester, disableAnimations: true);

    await tester.tap(spine());
    await tester.pump();
    await tester.pump(AppMotion.heroReduced ~/ 2);

    expect(find.byType(SpineCoverShuttle), findsNothing);
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.byType(BookDetailPage),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, closeTo(0.5, 0.05));

    await tester.pumpAndSettle();
    expect(find.byType(BookDetailPage), findsOneWidget);
  });

  testWidgets('the text waits for the cover to land, then rises in', (
    tester,
  ) async {
    await pumpPile(tester);

    await tester.tap(spine());
    await tester.pump();
    await tester.pump(_halfway);

    double titleOpacity() => tester
        .widget<Opacity>(
          find
              .ancestor(
                of: find.text('Frank Herbert · 412 pages'),
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;
    expect(titleOpacity(), 0);

    await tester.pump(AppMotion.hero);
    await tester.pump(AppMotion.heroContentFade ~/ 2);
    expect(titleOpacity(), inExclusiveRange(0, 1));

    await tester.pumpAndSettle();
    expect(titleOpacity(), 1);
  });

  group('swiping back on Android', () {
    Future<void> back(
      WidgetTester tester,
      String method, [
      double? progress,
      Offset touch = const Offset(5, 300),
    ]) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/backgesture',
        const StandardMethodCodec().encodeMethodCall(
          MethodCall(
            method,
            progress == null
                ? null
                : {
                    'touchOffset': [touch.dx, touch.dy],
                    'progress': progress,
                    'swipeEdge': 0,
                  },
          ),
        ),
        (_) {},
      );
      await tester.pump();
    }

    Future<void> swipeTo(WidgetTester tester, double progress) async {
      await back(tester, 'startBackGesture', 0);
      await back(tester, 'updateBackGestureProgress', progress / 2);
      await back(tester, 'updateBackGestureProgress', progress);
    }

    Future<void> openDetail(
      WidgetTester tester, {
      bool disableAnimations = false,
    }) async {
      await pumpPile(tester, disableAnimations: disableAnimations);
      await tester.tap(spine());
      await tester.pumpAndSettle();
    }

    NavigatorState navigator(WidgetTester tester) =>
        Navigator.of(tester.element(find.byType(PilePage)));

    double pageOpacity(WidgetTester tester) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.byType(BookDetailPage),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    double coverDy(WidgetTester tester) =>
        tester.getCenter(find.byType(SpineCoverShuttle)).dy;

    testWidgets('previews the pile, and the page follows the finger', (
      tester,
    ) async {
      await openDetail(tester);
      final pileRect = tester.getRect(find.byType(PilePage));

      await swipeTo(tester, 0.2);
      final opacity = pageOpacity(tester);
      final cover = coverDy(tester);
      expect(opacity, inExclusiveRange(0.5, 0.95));

      await back(tester, 'updateBackGestureProgress', 0.35);
      expect(pageOpacity(tester), inExclusiveRange(0, opacity));
      expect(coverDy(tester), greaterThan(cover));
      expect(tester.getRect(find.byType(PilePage)), pileRect);

      await back(tester, 'updateBackGestureProgress', 0.2);
      expect(pageOpacity(tester), opacity);
      expect(coverDy(tester), cover);
      expect(find.byType(BookDetailPage), findsOneWidget);
    });

    testWidgets('letting go flies the cover on from where it was', (
      tester,
    ) async {
      await openDetail(tester);
      await swipeTo(tester, 0.3);
      var opacity = pageOpacity(tester);
      var cover = coverDy(tester);

      await back(tester, 'commitBackGesture');
      for (var frame = 0; frame < 6; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(pageOpacity(tester), lessThanOrEqualTo(opacity));
        expect(coverDy(tester), greaterThanOrEqualTo(cover));
        opacity = pageOpacity(tester);
        cover = coverDy(tester);
      }

      await tester.pumpAndSettle();
      expect(find.byType(BookDetailPage), findsNothing);
      expect(find.byType(SpineCoverShuttle), findsNothing);
      expect(spine(), findsOneWidget);
      expect(navigator(tester).userGestureInProgress, isFalse);
    });

    testWidgets('letting go at the far edge pops the page', (tester) async {
      await openDetail(tester);
      await swipeTo(tester, 1);

      await back(tester, 'commitBackGesture');
      await tester.pumpAndSettle();

      expect(find.byType(BookDetailPage), findsNothing);
      expect(spine(), findsOneWidget);
      expect(navigator(tester).userGestureInProgress, isFalse);
    });

    testWidgets('cancelling puts the page and the cover back', (tester) async {
      await openDetail(tester);
      final cover = tester.getRect(find.byType(BookCover));
      await swipeTo(tester, 0.4);

      await back(tester, 'cancelBackGesture');
      await tester.pumpAndSettle();

      expect(pageOpacity(tester), 1);
      expect(find.byType(SpineCoverShuttle), findsNothing);
      expect(tester.getRect(find.byType(BookCover)), cover);
      expect(navigator(tester).userGestureInProgress, isFalse);

      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await tester.pump(_halfway);
      expect(find.byType(SpineCoverShuttle), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(BookDetailPage), findsNothing);
    });

    testWidgets('with reduce motion there is no preview, just the fade', (
      tester,
    ) async {
      await openDetail(tester, disableAnimations: true);
      await swipeTo(tester, 0.4);
      expect(pageOpacity(tester), 1);

      await back(tester, 'commitBackGesture');
      await tester.pump(AppMotion.heroReduced ~/ 2);
      expect(pageOpacity(tester), inExclusiveRange(0, 1));
      expect(find.byType(SpineCoverShuttle), findsNothing);

      await tester.pumpAndSettle();
      expect(find.byType(BookDetailPage), findsNothing);
    });

    testWidgets('the back button pops without a preview', (tester) async {
      await openDetail(tester);
      await back(tester, 'startBackGesture', 0, Offset.zero);
      expect(navigator(tester).userGestureInProgress, isFalse);

      await back(tester, 'commitBackGesture');
      await tester.pumpAndSettle();
      expect(find.byType(BookDetailPage), findsNothing);
    });

    testWidgets('a sheet over the page is what closes', (tester) async {
      await openDetail(tester);
      showModalBottomSheet<void>(
        context: tester.element(find.byType(BookDetailPage)),
        builder: (_) => const Text('sheet'),
      ).ignore();
      await tester.pumpAndSettle();

      await swipeTo(tester, 0.4);
      expect(pageOpacity(tester), 1);
      await back(tester, 'commitBackGesture');
      await tester.pumpAndSettle();

      expect(find.text('sheet'), findsNothing);
      expect(find.byType(BookDetailPage), findsOneWidget);
    });

    testWidgets('a sheet that opens during the swipe stays', (tester) async {
      await openDetail(tester);
      await swipeTo(tester, 0.3);
      showModalBottomSheet<void>(
        context: tester.element(find.byType(BookDetailPage)),
        builder: (_) => const Text('sheet'),
      ).ignore();
      await tester.pump();

      await back(tester, 'commitBackGesture');
      await tester.pumpAndSettle();

      expect(find.text('sheet'), findsOneWidget);
      expect(pageOpacity(tester), 1);
      expect(navigator(tester).userGestureInProgress, isFalse);
    });

    testWidgets('a page that leaves during the swipe ends it', (tester) async {
      await openDetail(tester);
      await swipeTo(tester, 0.3);
      navigator(tester).pop();
      await tester.pumpAndSettle();
      expect(find.byType(BookDetailPage), findsNothing);
      expect(find.byType(PilePage), findsOneWidget);
      expect(spine(), findsOneWidget);
      expect(navigator(tester).userGestureInProgress, isFalse);
    });
  });
}
