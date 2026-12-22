import 'package:book_shelved/app.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:book_shelved/features/settings/settings_page.dart';
import 'package:book_shelved/features/wrapped/wrapped_archive_page.dart';
import 'package:book_shelved/features/wrapped/wrapped_page.dart';
import 'package:book_shelved/features/wrapped/wrapped_season.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/app_dependencies.dart';

class _FakeRepository;

void main() {
  testWidgets('App shows the pile at /', (tester) async {
    await tester.pumpWidget(App(repositories: AppDependencies().providers));
    await tester.pumpAndSettle();

    expect(find.byType(PilePage), findsOneWidget);
  });

  testWidgets('App provides the repositories it is given to every route', (
    tester,
  ) async {
    final repository = _FakeRepository();

    await tester.pumpWidget(
      App(
        repositories: [
          ...AppDependencies().providers,
          RepositoryProvider<_FakeRepository>.value(value: repository),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(PilePage));
    expect(context.read<_FakeRepository>(), same(repository));
  });

  testWidgets('the settings button in the pile header opens Settings', (
    tester,
  ) async {
    await tester.pumpWidget(App(repositories: AppDependencies().providers));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets('the pile header has no Wrapped pill outside December', (
    tester,
  ) async {
    await tester.pumpWidget(App(repositories: AppDependencies().providers));
    await tester.pumpAndSettle();

    expect(find.textContaining('Wrapped'), findsNothing);
  });

  testWidgets('in December the Wrapped pill opens this year', (tester) async {
    final deps = AppDependencies()
      ..season = WrappedSeason(now: () => DateTime(2026, 12, 22));
    await tester.pumpWidget(App(repositories: deps.providers));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Wrapped 2026'));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(find.byType(WrappedPage), findsOneWidget);
  });

  testWidgets('Settings opens the Wrapped archive', (tester) async {
    await tester.pumpWidget(App(repositories: AppDependencies().providers));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    final row = find.text('Your Wrapped years');
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(find.byType(WrappedArchivePage), findsOneWidget);
  });

  testWidgets('the status bar icons follow the theme on every page', (
    tester,
  ) async {
    for (final (page, icons) in [
      (Brightness.light, Brightness.dark),
      (Brightness.dark, Brightness.light),
    ]) {
      tester.platformDispatcher.platformBrightnessTestValue = page;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(App(repositories: AppDependencies().providers));
      await tester.pumpAndSettle();
      expect(SystemChrome.latestStyle?.statusBarIconBrightness, icons);
    }
  });
}
