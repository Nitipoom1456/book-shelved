import 'dart:async';

import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/lifetime_shop.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/account/move_in_stage.dart';
import 'package:book_shelved/features/paywall/paywall_page.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

const _account = Account(id: 'u1', providers: {SignInProvider.apple});

void main() {
  late AppDependencies deps;

  setUp(() {
    deps = AppDependencies();
    deps.shop.isOpen = true;
    deps.auth.providers = SignInProvider.values.toSet();
  });

  Future<void> open(WidgetTester tester, [String route = '/paywall']) async {
    await tester.pumpWidget(App(repositories: deps.providers));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  const buy = 'Get Lifetime · ฿399.00';

  testWidgets('buying signs in first, then buys and returns to the pile', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, buy);
    expect(deps.shop.buys, 0);
    await tap(tester, 'Sign in with Google');

    expect(deps.shop.buys, 1);
    expect(find.byType(PaywallPage), findsNothing);
    expect(find.byType(PilePage), findsOneWidget);
    expect(find.text('Lifetime is yours. Thank you!'), findsOneWidget);
  });

  testWidgets('closing the sign-in sheet buys nothing', (tester) async {
    await open(tester);
    await tap(tester, buy);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(deps.shop.buys, 0);
    expect(find.text(buy), findsOneWidget);
  });

  testWidgets('restoring signs in first too', (tester) async {
    await open(tester);
    await tap(tester, 'Restore purchase');
    await tap(tester, 'Sign in with Apple');

    expect(deps.shop.restores, 1);
    expect(find.byType(PilePage), findsOneWidget);
  });

  testWidgets('an account that turns out to have Lifetime leaves the paywall', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'Already have an account? Sign in');
    await tap(tester, 'Sign in with Apple');
    expect(find.text('Signed in with Apple'), findsOneWidget);

    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    await tester.pumpAndSettle();
    expect(deps.shop.buys, 0);
    expect(find.byType(PaywallPage), findsNothing);
  });

  for (final (outcome, message) in const [
    (PurchaseOutcome.cancelled, null),
    (
      PurchaseOutcome.pending,
      'The payment is waiting for approval. '
          'Lifetime turns on by itself once it goes through.',
    ),
    (
      PurchaseOutcome.offline,
      'Can’t reach the store. Check the internet and try again.',
    ),
    (
      PurchaseOutcome.failed,
      'The purchase didn’t go through. '
          'If you were charged, tap Restore purchase.',
    ),
  ]) {
    testWidgets('buying that ends $outcome', (tester) async {
      deps.auth.user = _account;
      deps.shop.outcome = outcome;
      await open(tester);
      await tap(tester, buy);

      expect(find.text(buy), findsOneWidget);
      final notes = tester
          .widgetList<Semantics>(find.byType(Semantics))
          .where((s) => s.properties.liveRegion ?? false);
      if (message == null) {
        expect(notes, isEmpty);
      } else {
        expect(find.text(message), findsOneWidget);
      }
    });
  }

  for (final (outcome, message) in const [
    (
      PurchaseOutcome.nothingToRestore,
      'No Lifetime purchase was found for this store account.',
    ),
    (
      PurchaseOutcome.failed,
      'Couldn’t restore the purchase. Try again in a moment.',
    ),
  ]) {
    testWidgets('restoring that ends $outcome', (tester) async {
      deps.auth.user = _account;
      deps.shop.outcome = outcome;
      await open(tester);
      await tap(tester, 'Restore purchase');

      expect(find.text(message), findsOneWidget);
    });
  }

  testWidgets('a second tap while buying does nothing', (tester) async {
    deps.auth.user = _account;
    final working = Completer<void>();
    deps.shop.working = working.future;
    await open(tester);
    await tester.tap(find.text(buy));
    await tester.pump();

    expect(find.bySemanticsLabel('Talking to the store'), findsOneWidget);
    await tester.tap(find.byType(FilledButton).last);
    expect(deps.shop.buys, 1);
    working.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('without a price it says so and asks again', (tester) async {
    deps.shop.priceText = null;
    await open(tester);
    expect(
      find.text('The store didn’t answer, so we can’t show the price.'),
      findsOneWidget,
    );

    deps.shop.priceText = '฿399.00';
    await tap(tester, 'Try again');
    expect(find.text(buy), findsOneWidget);
    expect(deps.shop.buys, 0);
  });

  testWidgets('a build that sells nothing says coming soon', (tester) async {
    deps.shop.isOpen = false;
    await open(tester);

    expect(find.text('Coming soon'), findsOneWidget);
    expect(find.text('Restore purchase'), findsNothing);
  });

  testWidgets('who has Lifetime cannot buy it again', (tester) async {
    deps.auth.user = _account;
    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    await open(tester);

    expect(find.text('You have Lifetime'), findsOneWidget);
    expect(find.text('Restore purchase'), findsNothing);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed,
      isNull,
    );
  });

  testWidgets('Settings leads to the paywall while free', (tester) async {
    await open(tester, '/settings');
    await tap(tester, 'Gong Book Lifetime');
    expect(find.byType(PaywallPage), findsOneWidget);

    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/settings');
    await tester.pumpAndSettle();
    expect(find.text('Gong Book Lifetime'), findsNothing);
  });

  group('alone', () {
    Future<void> show(
      WidgetTester tester, {
      Locale locale = const Locale('en'),
      String terms = '',
      String privacy = '',
    }) async {
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: deps.providers,
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PaywallPage(terms: terms, privacy: privacy),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('links to the terms and the privacy policy when they exist', (
      tester,
    ) async {
      await show(tester, terms: 'https://gong.test/terms');
      expect(find.text('Privacy'), findsNothing);
      await tap(tester, 'Terms');

      expect(deps.stores.opened, [Uri.parse('https://gong.test/terms')]);
    });

    for (final locale in const [Locale('en'), Locale('th')]) {
      testWidgets('fits a small phone with large text ($locale)', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(320, 568)
          ..devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        deps.auth.user = _account;
        deps.shop.outcome = PurchaseOutcome.failed;
        when(
          () => deps.books.booksWithStatus(any()),
        ).thenAnswer((_) async => [storedBook(const NewBook(title: 'Dune'))]);
        await show(tester, locale: locale);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(MoveInStage), findsOneWidget);
      });
    }
  });
}
