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
}
