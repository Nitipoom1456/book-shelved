import 'dart:async';

import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/sync/sync_service.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:book_shelved/features/pile/widgets/desk.dart';
import 'package:book_shelved/features/pile/widgets/pile_view.dart';
import 'package:book_shelved/features/pile/widgets/pull_to_sync.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';
import 'pile_test_kit.dart';

void main() {
  late AppDependencies deps;

  setUp(() => deps = AppDependencies());

  Future<void> show(
    WidgetTester tester, {
    int pile = 20,
    int reading = 0,
  }) async {
    tester.view
      ..physicalSize = phone
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(() => deps.books.watchPile(any()))
        .thenAnswer((_) => Stream.value(pileBooks(pile)));
    when(deps.books.watchDesk).thenAnswer(
      (_) => Stream.value([
        for (var i = 0; i < reading; i++)
          pileBook('r$i', status: BookStatus.reading),
      ]),
    );
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: deps.providers,
        child: MaterialApp(
          theme: AppTheme.paper.data(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PilePage(),
        ),
      ),
    );
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> pull(WidgetTester tester, {Finder? on}) async {
    await tester.fling(
      on ?? find.byKey(PileView.scrollKey),
      const Offset(0, 450),
      900,
    );
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  for (final count in [1, 3, 20]) {
    testWidgets(
      'pulling a pile of $count syncs',
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
      (tester) async {
        deps.sync.status = SyncStatus.synced;
        final working = Completer<void>();
        deps.sync.working = working.future;
        await show(tester, pile: count);
        await pull(tester);

        expect(deps.sync.asked, 1);
        expect(find.byType(RefreshProgressIndicator), findsOneWidget);
        working.complete();
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(find.byType(RefreshProgressIndicator), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
      },
    );
  }

  testWidgets('an empty pile keeps its place and can be pulled', (
    tester,
  ) async {
    deps.sync.status = SyncStatus.synced;
    await show(tester, pile: 0);
    final message = find.ancestor(
      of: find.text('Zero books waiting. Impressive.'),
      matching: find.byType(Column),
    );
    final area = tester.getRect(find.byType(PullToSync));
    expect(
      tester.getCenter(message.first),
      offsetMoreOrLessEquals(area.center),
    );

    await pull(tester, on: find.byType(PullToSync));
    expect(deps.sync.asked, 1);
  });

  testWidgets('pulling without a connection says so', (tester) async {
    deps.sync
      ..status = SyncStatus.synced
      ..after = SyncStatus.offline;
    await show(tester);
    await pull(tester);
    expect(find.textContaining('You’re offline'), findsOneWidget);
  });

  testWidgets('pulling does nothing while sync is off', (tester) async {
    await show(tester);
    await pull(tester);
    expect(deps.sync.asked, 0);
    expect(find.byType(RefreshProgressIndicator), findsNothing);
  });

  testWidgets('a desk filled on two phones shows every book', (tester) async {
    await show(tester, reading: 5);
    for (var i = 0; i < 5; i++) {
      expect(
        find.descendant(of: find.byType(Desk), matching: find.text('Book r$i')),
        findsOneWidget,
      );
    }
    expect(find.byKey(Desk.emptySlotKey), findsNothing);
    expect(find.text('5 of 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
