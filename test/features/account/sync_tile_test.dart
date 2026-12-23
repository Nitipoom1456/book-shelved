import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  late AppDependencies deps;

  setUp(() {
    deps = AppDependencies();
    deps.auth.user = const Account(id: 'u1', providers: {SignInProvider.apple});
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(App(repositories: deps.providers));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/settings');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Sign out'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('says nothing about sync while it is off', (tester) async {
    await open(tester);
    expect(find.text('Sync'), findsNothing);
  });

  testWidgets('shows each status and syncs when tapped', (tester) async {
    deps.sync.status = SyncStatus.offline;
    await open(tester);
    expect(find.textContaining('You’re offline'), findsOneWidget);

    await tester.tap(find.text('Sync'));
    await tester.pumpAndSettle();
    expect(deps.sync.asked, 1);
    expect(find.text('Up to date'), findsOneWidget);

    deps.sync.show(SyncStatus.syncing);
    await tester.pump();
    await tester.pump();
    expect(find.text('Syncing your books'), findsOneWidget);

    deps.sync.show(SyncStatus.failed);
    await tester.pumpAndSettle();
    expect(find.textContaining('couldn’t sync'), findsOneWidget);
  });
}
