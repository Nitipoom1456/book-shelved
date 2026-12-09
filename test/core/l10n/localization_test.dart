import 'package:book_shelved/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpWithDeviceLocales(
  WidgetTester tester,
  List<Locale> locales,
) async {
  tester.platformDispatcher.localesTestValue = locales;
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(const App());
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('English device shows the pile title in English', (tester) async {
    await _pumpWithDeviceLocales(tester, const [Locale('en', 'US')]);

    expect(find.text('Your pile'), findsOneWidget);
  });

  testWidgets('Thai device shows the pile title in Thai', (tester) async {
    await _pumpWithDeviceLocales(tester, const [Locale('th', 'TH')]);

    expect(find.text('กองดอง'), findsOneWidget);
  });

  testWidgets('unsupported device locale falls back to English', (
    tester,
  ) async {
    await _pumpWithDeviceLocales(tester, const [Locale('fr', 'FR')]);

    expect(find.text('Your pile'), findsOneWidget);
  });
}
