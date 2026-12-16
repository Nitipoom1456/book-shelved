import 'package:book_shelved/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_dependencies.dart';

Future<void> _pumpWithDeviceLocales(
  WidgetTester tester,
  List<Locale> locales,
) async {
  tester.platformDispatcher.localesTestValue = locales;
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(App(repositories: AppDependencies().providers));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('English device names the main pile in English', (tester) async {
    await _pumpWithDeviceLocales(tester, const [Locale('en', 'US')]);

    expect(find.text('Main'), findsOneWidget);
  });

  testWidgets('Thai device names the main pile in Thai', (tester) async {
    await _pumpWithDeviceLocales(tester, const [Locale('th', 'TH')]);

    expect(find.text('กองหลัก'), findsOneWidget);
  });

  testWidgets('unsupported device locale falls back to English', (
    tester,
  ) async {
    await _pumpWithDeviceLocales(tester, const [Locale('fr', 'FR')]);

    expect(find.text('Main'), findsOneWidget);
  });

  testWidgets('English device names the app Gong Book', (tester) async {
    await _pumpWithDeviceLocales(tester, const [Locale('en', 'US')]);

    expect(tester.widget<Title>(find.byType(Title)).title, 'Gong Book');
  });

  testWidgets('Thai device names the app in Thai', (tester) async {
    await _pumpWithDeviceLocales(tester, const [Locale('th', 'TH')]);

    expect(tester.widget<Title>(find.byType(Title)).title, 'กองบุ๊ค');
  });
}
