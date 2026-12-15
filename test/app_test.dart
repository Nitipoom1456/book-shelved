import 'package:book_shelved/app.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:book_shelved/features/settings/settings_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
