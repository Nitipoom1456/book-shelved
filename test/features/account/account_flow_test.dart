import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/api/api_problem.dart';
import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/account/account_section.dart';
import 'package:book_shelved/features/account/sign_in_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_dependencies.dart';

const _account = Account(id: 'u1', providers: {SignInProvider.apple});

void main() {
  late AppDependencies deps;

  setUp(() => deps = AppDependencies());

  Future<void> open(WidgetTester tester, String route) async {
    await tester.pumpWidget(App(repositories: deps.providers));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
    await tester.pumpAndSettle();
  }

  Future<void> reveal(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('without a server the paywall offers no sign-in', (tester) async {
    await open(tester, '/paywall');

    expect(find.text('Coming soon'), findsOneWidget);
    expect(find.text('Already have an account? Sign in'), findsNothing);
  });

  testWidgets('the paywall signs in through the sheet', (tester) async {
    deps.auth.providers = SignInProvider.values.toSet();
    await open(tester, '/paywall');

    await tester.ensureVisible(find.text('Already have an account? Sign in'));
    await tester.tap(find.text('Already have an account? Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in with Google'));
    await tester.pumpAndSettle();

    expect(find.byType(SignInSheet), findsNothing);
    expect(find.text('Signed in with Google'), findsOneWidget);
    expect(find.text('Already have an account? Sign in'), findsNothing);
  });

  testWidgets('a failed sign-in keeps the sheet and says so', (tester) async {
    deps.auth
      ..providers = {SignInProvider.apple}
      ..error = const ApiProblem(status: ApiProblem.unreachable);
    await open(tester, '/sign-in');

    expect(find.text('Sign in with Google'), findsNothing);
    await tester.tap(find.text('Sign in with Apple'));
    await tester.pumpAndSettle();

    expect(find.byType(SignInSheet), findsOneWidget);
    expect(
      find.text('Can’t reach Gong Book. Check the internet and try again.'),
      findsOneWidget,
    );
  });

  testWidgets('settings never mentions accounts while signed out', (
    tester,
  ) async {
    deps.auth.providers = SignInProvider.values.toSet();
    await open(tester, '/settings');
    await tester.drag(find.byType(ListView).last, const Offset(0, -5000));
    await tester.pumpAndSettle();

    expect(find.byType(AccountSection), findsNothing);
    expect(find.textContaining('Sign in'), findsNothing);
  });

  testWidgets('settings signs out', (tester) async {
    deps.auth.user = _account;
    await open(tester, '/settings');
    await reveal(tester, 'Sign out');

    expect(find.text('Signed in with Apple'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(deps.auth.user, isNull);
    expect(find.byType(AccountSection), findsNothing);
  });

  testWidgets('settings adds the other sign-in', (tester) async {
    deps.auth
      ..providers = SignInProvider.values.toSet()
      ..user = _account;
    await open(tester, '/settings');
    await reveal(tester, 'Add Google');

    await tester.tap(find.text('Add Google'));
    await tester.pumpAndSettle();

    expect(deps.auth.links, [SignInProvider.google]);
    expect(find.text('Add Google'), findsNothing);
    expect(
      find.text('Apple and Google both open this account'),
      findsOneWidget,
    );
    expect(
      find.text('Added. You can now sign in with either one.'),
      findsOneWidget,
    );
  });

  testWidgets('a sign-in with its own account says which one to keep', (
    tester,
  ) async {
    deps.auth
      ..providers = SignInProvider.values.toSet()
      ..user = _account
      ..error = const ApiProblem(status: 409, type: ApiProblem.signInTaken);
    await open(tester, '/settings');
    await reveal(tester, 'Add Google');
    await tester.tap(find.text('Add Google'));
    await tester.pumpAndSettle();

    expect(
      find.text('Your Google sign-in already has its own account'),
      findsOneWidget,
    );
    expect(find.textContaining('Keep the one with Lifetime'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInTakenDialog), findsNothing);
    expect(deps.auth.user, _account);
  });

  testWidgets('another phone was first with a different Google', (
    tester,
  ) async {
    deps.auth
      ..providers = SignInProvider.values.toSet()
      ..user = _account
      ..linkedElsewhere = Account(
        id: 'u1',
        providers: SignInProvider.values.toSet(),
      )
      ..error = const ApiProblem(status: 409, type: ApiProblem.alreadyLinked);
    await open(tester, '/settings');
    await reveal(tester, 'Add Google');
    await tester.tap(find.text('Add Google'));
    await tester.pumpAndSettle();

    expect(
      find.text('This account already has a different Google sign-in.'),
      findsOneWidget,
    );
    expect(find.text('Add Google'), findsNothing);
  });

  testWidgets('deleting the account asks first', (tester) async {
    deps.auth.user = _account;
    await open(tester, '/settings');
    await reveal(tester, 'Delete account');

    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();
    expect(deps.auth.user, _account);

    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(DeleteAccountDialog.confirmKey));
    await tester.pumpAndSettle();

    expect(deps.auth.user, isNull);
    expect(
      find.text('Account deleted. Your books are still on this phone.'),
      findsOneWidget,
    );
  });

  for (final (name, screen) in const [
    ('sheet', SignInSheet()),
    ('dialog', SignInTakenDialog('Google')),
  ]) {
    for (final locale in const [Locale('en'), Locale('th')]) {
      testWidgets('the $name fits a small phone with large text ($locale)', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(320, 568)
          ..devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        deps.auth.providers = SignInProvider.values.toSet();

        await tester.pumpWidget(
          MultiRepositoryProvider(
            providers: deps.providers,
            child: MaterialApp(
              theme: AppTheme.light(),
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: screen),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('books put aside come back from Settings, signed out too', (
    tester,
  ) async {
    deps.sync.aside = 2;
    await open(tester, '/settings');
    await reveal(tester, '2 books put aside');
    await tester.tap(find.text('2 books put aside'));
    await tester.pumpAndSettle();

    expect(deps.sync.aside, 0);
    expect(find.textContaining('put aside'), findsNothing);
  });
}
