import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/data/spine_finish.dart';
import 'package:book_shelved/core/design_system/spine/book_spine.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/features/paywall/paywall_page.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:book_shelved/features/spine_finish/spine_finish_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  late AppDependencies deps;

  Book dune({
    BookStatus status = BookStatus.dong,
    SpineFinish? finish,
    String? photo,
  }) => Book(
    id: 'dune',
    title: 'Dune',
    authors: const [],
    status: status,
    pileId: Pile.defaultId,
    addedAt: DateTime.utc(2026),
    spineColor: 0xFF3F4A6B,
    spineFinish: finish,
    spinePhoto: photo,
  );

  void pileWears(SpineFinish finish) => when(deps.piles.watchPiles).thenAnswer(
    (_) => Stream.value([
      Pile(
        id: Pile.defaultId,
        name: 'Main',
        sortOrder: 0,
        createdAt: DateTime.utc(2026),
        spineFinish: finish,
      ),
      wishlistPile,
    ]),
  );

  setUp(() {
    deps = AppDependencies();
    deps.shop.isOpen = true;
    deps.auth
      ..providers = SignInProvider.values.toSet()
      ..user = const Account(id: 'u1', providers: {SignInProvider.apple});
    when(deps.piles.watchPiles)
        .thenAnswer((_) => Stream.value([mainPile, wishlistPile]));
    when(() => deps.books.setSpineFinish(any(), any()))
        .thenAnswer((_) async => dune());
    when(() => deps.piles.setSpineFinish(any(), any()))
        .thenAnswer((_) async {});
  });

  Future<void> open(
    WidgetTester tester,
    String route, {
    Book? book,
    Locale locale = const Locale('en'),
  }) async {
    tester.platformDispatcher
      ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      )
      ..localesTestValue = [locale];
    tester.view
      ..physicalSize = const Size(393, 852) * 3
      ..devicePixelRatio = 3;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    addTearDown(tester.view.reset);
    when(() => deps.books.watchBook('dune'))
        .thenAnswer((_) => Stream.value(book));
    when(() => deps.books.watchPile(Pile.defaultId))
        .thenAnswer((_) => Stream.value([?book]));
    await tester.pumpWidget(App(repositories: deps.providers));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openBook(
    WidgetTester tester,
    Book book, {
    String row = 'Spine finish',
    Locale locale = const Locale('en'),
  }) async {
    await open(tester, '/book/dune', book: book, locale: locale);
    await tester.scrollUntilVisible(
      find.text(row),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(tester, find.text(row));
  }

  Finder inSheet(Pattern label) => find.descendant(
    of: find.byType(SpineFinishSheet),
    matching: find.bySemanticsLabel(label),
  );

  SpineFinish? previewed(WidgetTester tester) => tester
      .widget<BookSpine>(
        find.descendant(
          of: find.byType(SpineFinishSheet),
          matching: find.byType(BookSpine),
        ),
      )
      .finish;

  bool selected(WidgetTester tester, String label) => tester
      .getSemantics(inSheet(label).first)
      .flagsCollection
      .isSelected
      .toBoolOrNull()!;

  testWidgets('Lifetime picks a finish for one book', (tester) async {
    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    pileWears(SpineFinish.foil);
    await openBook(tester, dune());
    expect(selected(tester, 'Same as pile'), isTrue);
    expect(previewed(tester), SpineFinish.foil);

    await tap(tester, inSheet('Leather'));
    expect(selected(tester, 'Leather'), isTrue);
    expect(previewed(tester), SpineFinish.leather);
    verifyNever(() => deps.books.setSpineFinish(any(), any()));

    await tap(tester, find.text('Use this finish'));

    expect(find.byType(SpineFinishSheet), findsNothing);
    verify(() => deps.books.setSpineFinish('dune', SpineFinish.leather))
        .called(1);
  });

  testWidgets('a book goes back to the finish of its pile', (tester) async {
    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    await openBook(tester, dune(finish: SpineFinish.cloth));
    expect(selected(tester, 'Cloth'), isTrue);

    await tap(tester, inSheet('Same as pile'));
    await tap(tester, find.text('Use this finish'));

    verify(() => deps.books.setSpineFinish('dune', null)).called(1);
  });

  testWidgets('a free user previews, pays, and the book wears it', (
    tester,
  ) async {
    await openBook(tester, dune());
    await tap(tester, inSheet('Gold foil'));
    expect(previewed(tester), SpineFinish.foil);

    await tap(tester, find.text('Use this finish with Lifetime'));
    expect(find.byType(PaywallPage), findsOneWidget);
    expect(find.text('Cloth, leather and gold spines'), findsOneWidget);
    verifyNever(() => deps.books.setSpineFinish(any(), any()));

    await tester.tap(find.text('Get Lifetime · ฿399.00'));
    await tester.pumpAndSettle();

    expect(find.byType(PilePage), findsOneWidget);
    verify(() => deps.books.setSpineFinish('dune', SpineFinish.foil)).called(1);
  });

  testWidgets('leaving the paywall comes back to the same preview', (
    tester,
  ) async {
    await openBook(tester, dune());
    await tap(tester, inSheet('Hardcover'));
    await tap(tester, find.text('Use this finish with Lifetime'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(previewed(tester), SpineFinish.hardcover);
    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    await tester.pumpAndSettle();
    verifyNever(() => deps.books.setSpineFinish(any(), any()));
    expect(find.text('Use this finish'), findsOneWidget);
  });

  testWidgets('a write that fails says so and keeps the sheet', (tester) async {
    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    when(() => deps.books.setSpineFinish(any(), any()))
        .thenThrow(Exception('disk'));
    await openBook(tester, dune());
    await tap(tester, inSheet('Cloth'));
    await tap(tester, find.text('Use this finish'));

    expect(find.byType(SpineFinishSheet), findsOneWidget);
    expect(find.text("Couldn't save that. Try again."), findsOneWidget);
  });

  for (final (name, book) in [
    ('a wish', dune(status: BookStatus.wish)),
    ('a spine photo', dune(photo: 'spine.png')),
  ]) {
    testWidgets('$name has no finish to pick', (tester) async {
      await open(tester, '/book/dune', book: book);
      await tester.scrollUntilVisible(
        find.text('SIZE AND SPINE'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.text('SIZE AND SPINE'), const Offset(0, -900));
      await tester.pumpAndSettle();

      expect(find.text('Spine finish'), findsNothing);
    });
  }

  testWidgets('a whole pile gets a finish from its menu', (tester) async {
    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    await open(tester, '/piles', book: dune());
    await tap(tester, find.byTooltip('More for Main'));
    await tap(tester, find.text('Spine finish'));

    expect(find.text('Spine finish · Main'), findsOneWidget);
    expect(inSheet('Same as pile'), findsNothing);
    expect(selected(tester, 'Plain'), isTrue);
    await tap(tester, inSheet('Cloth'));
    await tap(tester, find.text('Use this finish'));

    verify(() => deps.piles.setSpineFinish(Pile.defaultId, SpineFinish.cloth))
        .called(1);
  });

  testWidgets('an empty pile still shows a spine to try it on', (tester) async {
    await open(tester, '/piles');
    await tap(tester, find.byTooltip('More for Main'));
    await tap(tester, find.text('Spine finish'));

    expect(previewed(tester), SpineFinish.plain);
  });

  testWidgets('a wish pile has no finish', (tester) async {
    await open(tester, '/piles');
    await tap(tester, find.byTooltip('More for Wishlist'));

    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Spine finish'), findsNothing);
  });

  testWidgets('fits in Thai with large text', (tester) async {
    await open(tester, '/piles', book: dune(), locale: const Locale('th'));
    await tap(tester, find.byIcon(Icons.more_horiz).first);
    await tap(tester, find.text('ลายสันหนังสือ'));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();

    expect(find.text('ลายสัน · กองหลัก'), findsOneWidget);
    expect(inSheet('ทองฟอยล์'), findsOneWidget);
    expect(find.text('ใช้ลายนี้ด้วย Lifetime'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
