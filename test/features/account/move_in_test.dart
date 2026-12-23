import 'dart:async';

import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/api/api_client.dart';
import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/drift/app_database.dart';
import 'package:book_shelved/core/data/drift/drift_book_repository.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/sync/api_sync_service.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:book_shelved/features/account/move_in_cubit.dart';
import 'package:book_shelved/features/account/move_in_sheet.dart';
import 'package:book_shelved/features/account/move_in_stage.dart';
import 'package:book_shelved/features/account/sign_in_sheet.dart';
import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import '../../helpers/fake_sync_server.dart';

const _ask = 'Merge this device’s books into your account?';
const _moving = 'Moving your pile to the cloud…';
const _done = 'Your pile is in the cloud';

void main() {
  late AppDependencies deps;

  setUp(() => deps = AppDependencies());

  Future<void> frames(WidgetTester tester, [int count = 150]) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> signIn(WidgetTester tester) async {
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/paywall');
    await frames(tester);
    await tester.ensureVisible(find.text('Already have an account? Sign in'));
    await tester.tap(find.text('Already have an account? Sign in'));
    await frames(tester);
    await tester.tap(find.text('Sign in with Google'));
    await frames(tester);
  }

  void usePhone(WidgetTester tester) {
    tester.view
      ..physicalSize = const Size(375, 667)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('with the real sync', () {
    late AppDatabase database;
    late DriftBookRepository books;
    late FakeSyncServer server;
    late SyncConnection connection;
    late ApiSyncService sync;

    Future<void> openWith(WidgetTester tester, int count) async {
      usePhone(tester);
      database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      books = DriftBookRepository(database);
      server = FakeSyncServer();
      connection = SyncConnection(server);
      deps.auth.providers = SignInProvider.values.toSet();
      deps.entitlements.setForDevelopment(Entitlement.lifetime);
      final api = ApiClient(Uri.parse('https://api.test'), adapter: connection);
      sync = ApiSyncService(
        database: database,
        api: api,
        photos: server.photoSync(database, api),
        auth: deps.auth,
        entitlements: deps.entitlements,
      );
      await tester.runAsync(() async {
        for (var i = 0; i < count; i++) {
          await books.addBook(NewBook(title: 'Book $i'));
        }
      });
      when(() => deps.books.booksWithStatus(any())).thenAnswer(
        (call) => books.booksWithStatus(
          call.positionalArguments.single as Set<BookStatus>,
        ),
      );
      sync.start();
      await tester.pumpWidget(
        App(
          repositories: [
            ...deps.providers,
            RepositoryProvider<SyncService>.value(value: sync),
          ],
        ),
      );
      await frames(tester);
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      unawaited(sync.close());
      await frames(tester, 10);
    }

    testWidgets('a first sign-in moves 50 books up and says so', (
      tester,
    ) async {
      await openWith(tester, 50);
      await signIn(tester);
      await frames(tester);

      expect(find.byType(SignInSheet), findsNothing);
      expect(find.text(_done), findsOneWidget);
      expect(find.textContaining('50 books'), findsOneWidget);
      expect(server.rows('books'), hasLength(50));
      expect(server.rows('piles'), hasLength(2));
      expect(server.rows('status-events'), hasLength(50));

      await tester.tap(find.text('Back to the pile'));
      await frames(tester);
      expect(find.byType(MoveInSheet), findsNothing);
      await close(tester);
    });

    testWidgets('a second device asks, and Merge sends its books', (
      tester,
    ) async {
      await openWith(tester, 3);
      server.holdBook('Account');
      await signIn(tester);

      expect(find.byType(SignInSheet), findsNothing);
      expect(find.text(_ask), findsOneWidget);
      expect(find.textContaining('3 books on this phone'), findsOneWidget);
      expect(server.rows('books'), hasLength(1));

      await tester.tap(find.text('Merge'));
      await frames(tester, 300);
      expect(find.text(_done), findsOneWidget);
      expect(server.rows('books'), hasLength(4));

      await tester.tap(find.text('Back to the pile'));
      await frames(tester);
      expect(find.byType(MoveInSheet), findsNothing);
      await close(tester);
    });

    testWidgets('Keep account only sends nothing', (tester) async {
      await openWith(tester, 3);
      server.holdBook('Account');
      await signIn(tester);
      await tester.tap(find.text('Keep account only'));
      await frames(tester);

      expect(find.byType(MoveInSheet), findsNothing);
      expect(server.rows('books'), hasLength(1));
      expect(await books.booksWithStatus({BookStatus.dong}), hasLength(1));
      await close(tester);
    });

    testWidgets('signing out closes the question', (tester) async {
      await openWith(tester, 3);
      server.holdBook('Account');
      await signIn(tester);
      deps.auth.show(null);
      await frames(tester);

      expect(find.byType(MoveInSheet), findsNothing);
      await close(tester);
    });
  });

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(App(repositories: deps.providers));
    await tester.pumpAndSettle();
  }

  testWidgets('back leaves the question for later, Settings asks again', (
    tester,
  ) async {
    deps.auth.user = const Account(id: 'a', providers: {SignInProvider.google});
    deps.sync
      ..status = SyncStatus.waiting
      ..after = SyncStatus.waiting;
    await openApp(tester);
    expect(find.text(_ask), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(_ask), findsNothing);
    expect(deps.sync.answers, isEmpty);

    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/settings');
    await tester.pumpAndSettle();
    final tile = find.textContaining('Waiting for you');
    await tester.scrollUntilVisible(
      tile,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text(_ask), findsOneWidget);
  });

  testWidgets('the upload says when it is offline and can be hidden', (
    tester,
  ) async {
    await openApp(tester);
    deps.sync
      ..show(SyncStatus.syncing)
      ..move((sent: 0, total: 10));
    await tester.pumpAndSettle();
    expect(find.text(_moving), findsOneWidget);

    deps.sync
      ..move((sent: 4, total: 10))
      ..show(SyncStatus.offline);
    await tester.pumpAndSettle();
    expect(find.textContaining('No connection right now'), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, closeTo(0.4, 0.001));

    await tester.tap(find.text('Carry on in the background'));
    await tester.pumpAndSettle();
    deps.sync
      ..move((sent: 10, total: 10))
      ..show(SyncStatus.synced);
    await tester.pumpAndSettle();
    expect(find.byType(MoveInSheet), findsNothing);
  });

  testWidgets('waits until the pile is on top', (tester) async {
    await openApp(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/settings');
    await tester.pumpAndSettle();
    deps.sync.show(SyncStatus.waiting);
    await tester.pumpAndSettle();
    expect(find.text(_ask), findsNothing);

    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/');
    await tester.pumpAndSettle();
    expect(find.text(_ask), findsOneWidget);
  });

  testWidgets('reduce motion skips the flight', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await openApp(tester);
    deps.sync
      ..show(SyncStatus.syncing)
      ..move((sent: 5, total: 10));
    await tester.pumpAndSettle();
    expect(tester.widget<MoveInStage>(find.byType(MoveInStage)).progress, 0.5);
    deps.sync.move((sent: 10, total: 10));
    for (var i = 0; i < 3; i++) {
      await tester.pump();
    }
    expect(find.text(_done), findsOneWidget);
  });

  testWidgets('fits a small phone with large Thai text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.paper.data(Brightness.light),
        locale: const Locale('th'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider(
          create: (_) => MoveInCubit(deps.sync),
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => MoveInSheet.show(context, const []),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ใช้แค่ในบัญชี'));
    await tester.pumpAndSettle();
    expect(deps.sync.answers, [false]);
  });

  test('books leave from the top and all arrive', () {
    for (final count in [1, 2, 5]) {
      expect(MoveInStage.flightOf(count - 1, count, 0), 0);
      expect(MoveInStage.flightOf(count - 1, count, 1), closeTo(1, 1e-9));
    }
    expect(
      MoveInStage.flightOf(0, 5, 0.3),
      greaterThan(MoveInStage.flightOf(1, 5, 0.3)),
    );
  });
}
