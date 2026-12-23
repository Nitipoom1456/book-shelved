import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/brand/brand_mark.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/design_system/tokens/app_motion.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:book_shelved/features/pile/widgets/pile_add_button.dart';
import 'package:book_shelved/features/splash/splash_cubit.dart';
import 'package:book_shelved/features/splash/splash_overlay.dart';
import 'package:book_shelved/features/splash/splash_painter.dart';
import 'package:book_shelved/features/splash/splash_reveal.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import '../pile/pile_test_kit.dart';

const _frame = Duration(milliseconds: 16);

class _MockHttpClient extends Mock implements HttpClient;

class _NetworkThatNeverAnswers extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = _MockHttpClient();
    when(() => client.getUrl(any()))
        .thenAnswer((_) => Completer<HttpClientRequest>().future);
    return client;
  }
}

Future<void> _launch(
  WidgetTester tester,
  SplashCubit splash, {
  List<Book>? pile,
  Stream<List<Book>>? pileStream,
  List<ScatterPosition> scatter = const [],
  List<Book> desk = const [],
  Set<String> keptCovers = const {},
  bool announceSeasons = false,
}) async {
  tester.view
    ..physicalSize = phone * 3
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final deps = AppDependencies();
  deps.coverCache.kept.addAll(keptCovers);
  deps.themes.announceSeasons = announceSeasons;
  when(deps.books.watchDesk).thenAnswer((_) => Stream.value(desk));
  when(() => deps.books.watchPile(any()))
      .thenAnswer((_) => pileStream ?? Stream.value(pile ?? pileBooks(8)));
  when(() => deps.piles.watchScatter(any()))
      .thenAnswer((_) => Stream.value(scatter));
  addTearDown(splash.close);
  await tester.pumpWidget(
    App(
      repositories: deps.providers,
      splash: splash,
      now: () => DateTime(2026, 12, 16),
    ),
  );
  await tester.pump();
}

Future<void> _play(WidgetTester tester, Duration length) async {
  for (var t = Duration.zero; t < length; t += _frame) {
    await tester.pump(_frame);
  }
}

SplashReveal _reveal(WidgetTester tester) =>
    tester.widget<SplashRevealScope>(find.byType(SplashRevealScope)).reveal;

Finder get _cover => find.descendant(
  of: find.byType(SplashOverlay),
  matching: find.byType(AbsorbPointer),
);

double _chromeOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .ancestor(
            of: find.byType(PileAddButton),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

bool _reaches(WidgetTester tester, Finder target) {
  final box = tester.renderObject(target);
  return tester
      .hitTestOnBinding(tester.getCenter(target))
      .path
      .any((entry) => entry.target == box);
}

Color _background(WidgetTester tester) {
  final scaffold = find.byType(Scaffold).first;
  return Color.alphaBlend(
    tester.widget<Scaffold>(scaffold).backgroundColor!,
    AppColors.of(tester.element(scaffold)).bgCanvas,
  );
}

void main() {
  testWidgets('holds for the minimum, then the pile grows out of the logo', (
    tester,
  ) async {
    final splash = SplashCubit();
    await _launch(tester, splash);
    await tester.pump();

    expect(_cover, findsOneWidget);
    await tester.pump(AppMotion.splashHoldMin - _frame * 2);
    expect(splash.state, SplashStage.holding);

    await tester.pump(_frame * 2);
    expect(splash.state, SplashStage.leaving);
    await tester.pump();

    final reveal = _reveal(tester);
    expect(reveal.timeline.grows, isTrue);
    expect(reveal.timeline.books, BrandMark.bookCount);
    expect(_background(tester), AppColors.light.brandCi);
    expect(_chromeOpacity(tester), 0);

    await _play(tester, AppMotion.splashChromeDelay);
    expect(_background(tester), AppColors.light.bgCanvas);

    await _play(tester, AppMotion.splashExit - AppMotion.splashChromeDelay);
    expect(splash.state, SplashStage.done);
    expect(_cover, findsNothing);
    expect(_chromeOpacity(tester), 1);
  });

  testWidgets('the status bar keeps the native splash icons until the '
      'background turns', (tester) async {
    Brightness? icons() => tester
        .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.descendant(
            of: find.byType(SplashOverlay),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          ),
        )
        .value
        .statusBarIconBrightness;
    final splash = SplashCubit();
    await _launch(tester, splash);
    await tester.pump();
    expect(icons(), Brightness.light);

    await tester.pump(AppMotion.splashHoldMin);
    await _play(tester, AppMotion.instant);
    expect(icons(), Brightness.light);

    await _play(tester, AppMotion.splashBackground - AppMotion.instant);
    expect(icons(), Brightness.dark);
  });

  testWidgets('a white spine has its edge before the pile takes over', (
    tester,
  ) async {
    final splash = SplashCubit();
    await _launch(
      tester,
      splash,
      pile: [pileBook('white', spineColor: 0xFFFFFFFF)],
    );
    await tester.pump(AppMotion.splashHoldMin);
    final overlay = find.descendant(
      of: find.byType(SplashOverlay),
      matching: find.byType(CustomPaint),
    );
    var strongest = 0.0;
    for (var t = Duration.zero; t < AppMotion.splashExit; t += _frame) {
      await tester.pump(_frame);
      if (overlay.evaluate().isEmpty) break;
      expect(
        overlay,
        paints..everything((method, arguments) {
          if (method == #drawRRect) {
            final paint = arguments[1] as Paint;
            if (paint.style == PaintingStyle.stroke) {
              strongest = math.max(strongest, paint.color.a);
            }
          }
          return true;
        }),
      );
    }
    expect(strongest, closeTo(AppColors.light.borderCover.a, 0.03));
  });

  testWidgets('the exit plays once', (tester) async {
    final splash = SplashCubit();
    await _launch(tester, splash);
    await tester.pump(AppMotion.splashHoldMin);
    await _play(tester, AppMotion.splashExit + _frame * 2);
    final stages = <SplashStage>[];
    final listening = splash.stream.listen(stages.add);
    addTearDown(listening.cancel);

    splash.ready();
    await _play(tester, AppMotion.splashHoldMax);

    expect(splash.state, SplashStage.done);
    expect(stages, isEmpty);
    expect(_cover, findsNothing);
  });

  testWidgets('touches wait until the splash is done', (tester) async {
    final splash = SplashCubit();
    await _launch(tester, splash);
    await tester.pump(AppMotion.splashHoldMin);
    await _play(tester, AppMotion.splashChromeDelay);

    final addButton = find.byType(PileAddButton);
    expect(_reaches(tester, addButton), isFalse);

    await _play(tester, AppMotion.splashExit);
    expect(_reaches(tester, addButton), isTrue);
  });

  testWidgets('a pile that never loads leaves at the maximum, cross-fading', (
    tester,
  ) async {
    final splash = SplashCubit();
    final never = StreamController<List<Book>>();
    addTearDown(never.close);
    await _launch(tester, splash, pileStream: never.stream);

    await tester.pump(AppMotion.splashHoldMax - _frame);
    expect(splash.state, SplashStage.holding);
    await tester.pump(_frame);
    expect(splash.state, SplashStage.leaving);
    await tester.pump();

    expect(_reveal(tester).timeline.grows, isFalse);
    await _play(tester, AppMotion.splashReduced + _frame);
    expect(splash.state, SplashStage.done);
  });

  testWidgets('a desk cover still on the network does not hold the splash', (
    tester,
  ) async {
    registerFallbackValue(Uri());
    final previous = HttpOverrides.current;
    HttpOverrides.global = _NetworkThatNeverAnswers();
    addTearDown(() => HttpOverrides.global = previous);
    final splash = SplashCubit();
    await _launch(
      tester,
      splash,
      desk: [
        Book(
          id: 'reading',
          title: 'On the desk',
          authors: const ['Someone'],
          status: BookStatus.reading,
          pileId: Pile.defaultId,
          addedAt: DateTime.utc(2026, 12, 10),
          coverUrl: 'https://covers.example/reading.jpg',
        ),
      ],
    );

    await tester.pump(AppMotion.splashHoldMin);
    expect(splash.state, SplashStage.leaving);
  });

  testWidgets('a desk cover kept on the device holds the splash', (
    tester,
  ) async {
    const url = 'https://covers.example/reading.jpg';
    final previous = HttpOverrides.current;
    HttpOverrides.global = _NetworkThatNeverAnswers();
    addTearDown(() => HttpOverrides.global = previous);
    final splash = SplashCubit();
    await _launch(
      tester,
      splash,
      keptCovers: {url},
      desk: [
        Book(
          id: 'reading',
          title: 'On the desk',
          authors: const ['Someone'],
          status: BookStatus.reading,
          pileId: Pile.defaultId,
          addedAt: DateTime.utc(2026, 12, 10),
          coverUrl: url,
        ),
      ],
    );

    await tester.pump(AppMotion.splashHoldMin);
    expect(splash.state, SplashStage.holding);
    await tester.pump(AppMotion.splashHoldMax - AppMotion.splashHoldMin);
    expect(splash.state, SplashStage.leaving);
  });

  testWidgets('a short pile grows only the logo books it has', (tester) async {
    final splash = SplashCubit();
    await _launch(tester, splash, pile: pileBooks(2));
    await tester.pump(AppMotion.splashHoldMin);
    await tester.pump();

    expect(_reveal(tester).timeline.books, 2);
    await _play(tester, AppMotion.splashExit);
    expect(splash.state, SplashStage.done);
  });

  testWidgets('an empty pile fades the logo away', (tester) async {
    final splash = SplashCubit();
    await _launch(tester, splash, pile: const []);
    await tester.pump(AppMotion.splashHoldMin);
    await tester.pump();

    final reveal = _reveal(tester);
    expect(reveal.timeline.grows, isTrue);
    expect(reveal.timeline.books, 0);
  });

  testWidgets('a scattered pile cross-fades', (tester) async {
    final splash = SplashCubit();
    final pile = pileBooks(3);
    await _launch(
      tester,
      splash,
      pile: pile,
      scatter: [
        for (final book in pile)
          ScatterPosition(bookId: book.id, x: 0.5, y: 0.5, angle: 0),
      ],
    );
    await tester.pump(AppMotion.splashHoldMin);
    await tester.pump();

    expect(_reveal(tester).timeline.grows, isFalse);
  });

  testWidgets('in dark mode the splash is the same and fades to the night', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final splash = SplashCubit();
    await _launch(tester, splash);
    await tester.pump(AppMotion.splashHoldMin);
    await tester.pump();

    final painter = tester.widget<CustomPaint>(
      find.descendant(
        of: find.byType(SplashOverlay),
        matching: find.byType(CustomPaint),
      ),
    );
    expect(
      painter.painter,
      isA<SplashPainter>()
          .having((it) => it.background, 'background', AppColors.dark.brandCi)
          .having((it) => it.mark, 'mark', AppColors.dark.brandOnCi),
    );
    expect(AppColors.dark.brandCi, AppColors.light.brandCi);
    expect(_background(tester), AppColors.dark.brandCi);

    await _play(tester, AppMotion.splashExit);
    expect(splash.state, SplashStage.done);
    expect(_background(tester), AppColors.dark.bgCanvas);
  });

  testWidgets('reduce motion cross-fades', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final splash = SplashCubit();
    await _launch(tester, splash);
    await tester.pump(AppMotion.splashHoldMin);
    await tester.pump();

    expect(_reveal(tester).timeline.grows, isFalse);
    expect(_chromeOpacity(tester), 1);
    await _play(tester, AppMotion.splashReduced + _frame);
    expect(splash.state, SplashStage.done);
  });

  testWidgets('without a splash the pile shows at once', (tester) async {
    await tester.pumpWidget(App(repositories: AppDependencies().providers));
    await tester.pumpAndSettle();

    expect(find.byType(PilePage), findsOneWidget);
    expect(find.byType(SplashOverlay), findsNothing);
    expect(find.byType(SplashRevealScope), findsNothing);
  });

  testWidgets('the seasonal theme card waits for the splash like the chrome', (
    tester,
  ) async {
    double cardOpacity() => tester
        .widget<Opacity>(
          find
              .ancestor(
                of: find.text('The Christmas theme is here'),
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;
    final splash = SplashCubit();
    await _launch(tester, splash, announceSeasons: true);
    await tester.pump();
    await tester.pump(AppMotion.splashHoldMin);
    await tester.pump();

    expect(cardOpacity(), 0);

    await _play(tester, AppMotion.splashExit);

    expect(splash.state, SplashStage.done);
    expect(cardOpacity(), 1);
  });
}
