import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/features/settings/settings_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  late AppDependencies deps;

  setUp(() => deps = AppDependencies());

  Future<void> pumpSettings(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: deps.providers,
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the gong sound is on by default and can be turned off', (
    tester,
  ) async {
    await pumpSettings(tester);

    expect(find.text('Ring the gong when you finish'), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );

    await tester.tap(find.text('Ring the gong when you finish'));
    await tester.pumpAndSettle();

    expect(deps.gong.soundOn, isFalse);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );
  });

  testWidgets('plays the gong on request', (tester) async {
    await pumpSettings(tester);

    await tester.tap(find.text('Hear the gong'));
    await tester.pump();

    expect(deps.gong.plays, 1);
  });

  testWidgets('gives each row its own accessibility target', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpSettings(tester);

    final hear = tester.getSemantics(find.text('Hear the gong'));
    expect(hear.label, 'Hear the gong');
    expect(
      hear.rect.height,
      tester.getSize(find.widgetWithText(ListTile, 'Hear the gong')).height,
    );
    semantics.dispose();
  });

  testWidgets('reads in Thai', (tester) async {
    await pumpSettings(tester, locale: const Locale('th'));

    expect(find.text('การตั้งค่า'), findsOneWidget);
    expect(find.text('ตีฆ้องเมื่ออ่านจบ'), findsOneWidget);
    expect(find.text('ฟังเสียงฆ้อง'), findsOneWidget);
  });
}
