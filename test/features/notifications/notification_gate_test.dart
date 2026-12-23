import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/notifications/notifications.dart';
import 'package:book_shelved/features/book_detail/book_detail_page.dart';
import 'package:book_shelved/features/notifications/notification_sheet.dart';
import 'package:book_shelved/features/paywall/paywall_page.dart';
import 'package:book_shelved/features/splash/splash_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  late AppDependencies deps;

  setUp(() => deps = AppDependencies());

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(App(repositories: deps.providers));
    await tester.pumpAndSettle();
  }

  testWidgets('asks once on first launch', (tester) async {
    deps.notifications.ask = true;
    await pumpApp(tester);

    expect(find.byType(NotificationSheet), findsOneWidget);
    expect(
      find.text('Want a nudge when a book turns 100 days?'),
      findsOneWidget,
    );
  });

  testWidgets('Not now closes the sheet and remembers', (tester) async {
    deps.notifications.ask = true;
    await pumpApp(tester);

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationSheet), findsNothing);
    expect(deps.notifications.settings.access, NotificationAccess.later);
    expect(deps.notifications.permissionRequests, 0);
  });

  testWidgets('back closes the sheet as Not now', (tester) async {
    deps.notifications.ask = true;
    await pumpApp(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(NotificationSheet), findsNothing);
    expect(deps.notifications.settings.access, NotificationAccess.later);
  });

  testWidgets('Turn on notifications shows the system dialog', (tester) async {
    deps.notifications.ask = true;
    await pumpApp(tester);

    await tester.tap(find.text('Turn on notifications'));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationSheet), findsNothing);
    expect(deps.notifications.permissionRequests, 1);
  });

  testWidgets('waits for the splash before asking', (tester) async {
    deps.notifications.ask = true;
    final splash = SplashCubit();
    addTearDown(splash.close);
    await tester.pumpWidget(App(repositories: deps.providers, splash: splash));
    await tester.pump();

    expect(find.byType(NotificationSheet), findsNothing);

    splash.left();
    await tester.pumpAndSettle();

    expect(find.byType(NotificationSheet), findsOneWidget);
  });

  testWidgets('does not ask again', (tester) async {
    await pumpApp(tester);

    expect(find.byType(NotificationSheet), findsNothing);
  });

  testWidgets('a tapped notification opens its book', (tester) async {
    await pumpApp(tester);

    deps.notifications.tapped.add('/book/dune');
    await tester.pumpAndSettle();

    expect(find.byType(BookDetailPage), findsOneWidget);
  });

  testWidgets('a notification that launched the app opens its book', (
    tester,
  ) async {
    deps.notifications
      ..ask = true
      ..launchRoute = '/book/dune';
    await pumpApp(tester);

    expect(find.byType(BookDetailPage), findsOneWidget);
    expect(find.byType(NotificationSheet), findsNothing);
  });

  testWidgets('a tapped home screen widget opens its book', (tester) async {
    await pumpApp(tester);

    deps.homeWidgets.tap('/book/dune');
    await tester.pumpAndSettle();

    expect(find.byType(BookDetailPage), findsOneWidget);
  });

  testWidgets('a widget that launched the app wins over the sheet', (
    tester,
  ) async {
    deps.notifications.ask = true;
    deps.homeWidgets.launchRoute = '/paywall';
    await pumpApp(tester);

    expect(find.byType(PaywallPage), findsOneWidget);
    expect(find.byType(NotificationSheet), findsNothing);
  });
}
