import 'package:book_shelved/core/data/pile.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/piles/piles_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

final Pile _work = Pile(
  id: 'work',
  name: 'Work',
  sortOrder: 1,
  createdAt: DateTime.utc(2026),
);

final Pile _wishlist = Pile(
  id: Pile.defaultWishId,
  name: 'Wishlist',
  sortOrder: 2,
  createdAt: DateTime.utc(2026),
  kind: PileKind.wish,
);

void main() {
  late AppDependencies deps;

  setUpAll(() => registerFallbackValue(PileKind.dong));

  setUp(() {
    deps = AppDependencies();
    when(deps.piles.watchPiles)
        .thenAnswer((_) => Stream.value([mainPile, _work, _wishlist]));
    when(deps.piles.watchStackCounts)
        .thenAnswer((_) => Stream.value({Pile.defaultId: 17, 'work': 6}));
    when(() => deps.piles.deletePile(any())).thenAnswer((_) async {});
    when(() => deps.piles.createPile(any(), any())).thenAnswer(
      (call) async => Pile(
        id: 'new',
        name: call.positionalArguments.first as String,
        sortOrder: 3,
        createdAt: DateTime.utc(2026),
        kind: call.positionalArguments.last as PileKind,
      ),
    );
  });

  Future<void> pumpPiles(WidgetTester tester, {Locale? locale}) async {
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: deps.providers,
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PilesPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('groups the piles by kind with their book counts', (
    tester,
  ) async {
    await pumpPiles(tester);

    expect(find.text('BOUGHT, NOT READ'), findsOneWidget);
    expect(find.text('WANTED, NOT BOUGHT'), findsOneWidget);
    expect(find.text('17 books · default'), findsOneWidget);
    expect(find.text('6 books'), findsOneWidget);
    expect(find.text('0 books · default'), findsOneWidget);
  });

  testWidgets('shows the default piles by their Thai names', (tester) async {
    await pumpPiles(tester, locale: const Locale('th'));

    expect(find.text('กองหลัก'), findsOneWidget);
    expect(find.text('กองทิพย์'), findsOneWidget);
    expect(find.text('Work'), findsOneWidget);
  });

  testWidgets('a default pile can be renamed but not deleted', (tester) async {
    await pumpPiles(tester);

    await tester.tap(find.byTooltip('More for Main'));
    await tester.pumpAndSettle();

    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Delete'), findsNothing);
  });

  testWidgets('deleting a pile says where its books go, then deletes it', (
    tester,
  ) async {
    await pumpPiles(tester);

    await tester.tap(find.byTooltip('More for Work'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Delete “Work”?'), findsOneWidget);
    expect(
      find.text(
        'Its 6 books move to Main. The books stay; only the pile goes.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Delete pile'));
    await tester.pumpAndSettle();

    verify(() => deps.piles.deletePile('work')).called(1);
  });

  testWidgets('keeping the pile deletes nothing', (tester) async {
    await pumpPiles(tester);

    await tester.tap(find.byTooltip('More for Work'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();

    verifyNever(() => deps.piles.deletePile(any()));
  });

  testWidgets('a free user is offered Lifetime instead of a new pile', (
    tester,
  ) async {
    await pumpPiles(tester);

    await tester.tap(find.text('New pile'));
    await tester.pumpAndSettle();

    expect(find.text('More piles come with Lifetime'), findsOneWidget);
    expect(find.text('Create pile'), findsNothing);

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    expect(find.text('More piles come with Lifetime'), findsNothing);
    verifyNever(() => deps.piles.createPile(any(), any()));
  });

  testWidgets('a new pile gets the name and the kind chosen', (tester) async {
    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    await pumpPiles(tester);

    await tester.tap(find.text('New pile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Tech');
    await tester.tap(find.text('Wanted'));
    await tester.pump();
    await tester.tap(find.text('Create pile'));
    await tester.pumpAndSettle();

    verify(() => deps.piles.createPile('Tech', PileKind.wish)).called(1);
    expect(find.text('Create pile'), findsNothing);
  });
}
