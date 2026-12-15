import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/entitlement/local_entitlement_service.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/themes/theme_cubit.dart';
import 'package:book_shelved/features/pile/widgets/season_theme_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  late FakeThemeStore store;
  final december = DateTime(2026, 12, 16);

  setUp(() => store = FakeThemeStore()..announceSeasons = true);

  Future<void> pumpCard(WidgetTester tester, {ThemeCubit? cubit}) async {
    const card = Scaffold(body: SeasonThemeCard());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: cubit == null
            ? card
            : BlocProvider.value(value: cubit, child: card),
      ),
    );
    await tester.pumpAndSettle();
  }

  ThemeCubit cubit(DateTime now) =>
      ThemeCubit(store, LocalEntitlementService(), now: () => now);

  testWidgets('announces Christmas in December', (tester) async {
    await pumpCard(tester, cubit: cubit(december));

    expect(find.text('The Christmas theme is here'), findsOneWidget);
    expect(find.text('Free all of December.'), findsOneWidget);
  });

  testWidgets('Use it switches to Christmas and closes the card', (
    tester,
  ) async {
    await pumpCard(tester, cubit: cubit(december));

    await tester.tap(find.text('Use it'));
    await tester.pumpAndSettle();

    expect(store.themeId, 'christmas');
    expect(find.text('The Christmas theme is here'), findsNothing);
  });

  testWidgets('Dismiss closes the card without switching', (tester) async {
    await pumpCard(tester, cubit: cubit(december));

    await tester.tap(find.byTooltip('Dismiss'));
    await tester.pumpAndSettle();

    expect(store.themeId, isNull);
    expect(store.seen, {'christmas-2026'});
    expect(find.text('The Christmas theme is here'), findsNothing);
  });

  testWidgets('shows nothing out of season', (tester) async {
    await pumpCard(tester, cubit: cubit(DateTime(2027, 1, 5)));

    expect(find.text('The Christmas theme is here'), findsNothing);
  });

  testWidgets('shows nothing without themes', (tester) async {
    await pumpCard(tester);

    expect(find.byType(SeasonThemeCard), findsOneWidget);
    expect(find.text('The Christmas theme is here'), findsNothing);
  });

  testWidgets('sits on the pile in December', (tester) async {
    final deps = AppDependencies();
    deps.themes.announceSeasons = true;
    await tester.pumpWidget(
      App(repositories: deps.providers, now: () => december),
    );
    await tester.pumpAndSettle();

    expect(find.text('The Christmas theme is here'), findsOneWidget);
  });
}
