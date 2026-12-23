import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/entitlement/dev_entitlement_switch.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/notifications/notifications.dart';
import 'package:book_shelved/core/notifications/reminder.dart';
import 'package:book_shelved/core/stores/book_store.dart';
import 'package:book_shelved/core/themes/custom_theme.dart';
import 'package:book_shelved/core/themes/theme_cubit.dart';
import 'package:book_shelved/features/settings/settings_page.dart';
import 'package:book_shelved/features/settings/widgets/theme_picker.dart';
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
    DateTime? now,
  }) async {
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: deps.providers,
        child: BlocProvider(
          create: (_) => ThemeCubit(
            deps.themes,
            deps.entitlements,
            now: () => now ?? DateTime(2027, 1, 5),
          ),
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const SettingsPage(),
          ),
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
      tester
          .widget<SwitchListTile>(
            find.widgetWithText(
              SwitchListTile,
              'Ring the gong when you finish',
            ),
          )
          .value,
      isTrue,
    );

    await tester.tap(find.text('Ring the gong when you finish'));
    await tester.pumpAndSettle();

    expect(deps.gong.soundOn, isFalse);
    expect(
      tester
          .widget<SwitchListTile>(
            find.widgetWithText(
              SwitchListTile,
              'Ring the gong when you finish',
            ),
          )
          .value,
      isFalse,
    );
  });

  testWidgets('Tilt to turn the pile is on by default and can be turned off', (
    tester,
  ) async {
    await pumpSettings(tester);
    final row = find.widgetWithText(SwitchListTile, 'Tilt to turn the pile');
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(row).value, isTrue);

    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(deps.tilt.tiltOn, isFalse);
    expect(tester.widget<SwitchListTile>(row).value, isFalse);
  });

  testWidgets('Tilt to turn the pile is off and locked under Reduce motion', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpSettings(tester);
    final row = find.widgetWithText(SwitchListTile, 'Tilt to turn the pile');
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();

    final tile = tester.widget<SwitchListTile>(row);
    expect(tile.value, isFalse);
    expect(tile.onChanged, isNull);
    expect(find.text('Off while Reduce motion is on.'), findsNWidgets(2));
    expect(deps.tilt.tiltOn, isTrue);
  });

  testWidgets('Shake to smash is on by default and can be turned off', (
    tester,
  ) async {
    await pumpSettings(tester);
    final row = find.widgetWithText(SwitchListTile, 'Shake to smash');
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(row).value, isTrue);
    expect(
      find.text(
        'A hard shake smashes the pile. A light shake only wobbles it.',
      ),
      findsOneWidget,
    );

    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(deps.shake.smashOn, isFalse);
    expect(tester.widget<SwitchListTile>(row).value, isFalse);
  });

  testWidgets('Shake to smash is off and locked under Reduce motion', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpSettings(tester);
    final row = find.widgetWithText(SwitchListTile, 'Shake to smash');
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();

    final tile = tester.widget<SwitchListTile>(row);
    expect(tile.value, isFalse);
    expect(tile.onChanged, isNull);
    expect(deps.shake.smashOn, isTrue);
  });

  testWidgets('the store region picks which stores come first', (tester) async {
    await pumpSettings(tester);
    final row = find.widgetWithText(ListTile, 'Store region');
    await tester.scrollUntilVisible(row, 200);
    await tester.pumpAndSettle();
    expect(find.text('Global'), findsOneWidget);

    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thailand').last);
    await tester.pumpAndSettle();

    expect(deps.stores.region, StoreRegion.thailand);
    expect(find.text('Thailand'), findsOneWidget);
  });

  testWidgets('the store region row fits large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpSettings(tester, locale: const Locale('th'));
    await tester.scrollUntilVisible(
      find.widgetWithText(ListTile, 'ภูมิภาคร้านหนังสือ'),
      200,
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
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

  testWidgets('reads the off card apart from the quiet hours', (tester) async {
    final semantics = tester.ensureSemantics();
    deps.notifications.settings = const NotificationSettings(
      access: NotificationAccess.denied,
    );
    await pumpSettings(tester);

    final card = tester.getSemantics(
      find.text('Your phone has them turned off'),
    );
    expect(card.label, isNot(contains('Quiet')));
    semantics.dispose();
  });

  SwitchListTile toggle(WidgetTester tester, String title) =>
      tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, title));

  testWidgets('every reminder type is on by default and can be turned off', (
    tester,
  ) async {
    await pumpSettings(tester);

    for (final title in [
      'Pile anniversaries',
      'Monthly summary',
      'Wrapped is ready',
    ]) {
      expect(toggle(tester, title).value, isTrue, reason: title);
    }
    expect(find.textContaining('Quiet 22:00–08:00'), findsOneWidget);

    await tester.tap(find.text('Monthly summary'));
    await tester.pumpAndSettle();

    expect(
      deps.notifications.settings.enabled,
      isNot(contains(ReminderKind.monthly)),
    );
    expect(toggle(tester, 'Monthly summary').value, isFalse);
  });

  testWidgets('after Not now, the switches wait for one button', (
    tester,
  ) async {
    deps.notifications.settings = const NotificationSettings(
      access: NotificationAccess.later,
    );
    await pumpSettings(tester);

    expect(find.text('Notifications are off'), findsOneWidget);
    expect(toggle(tester, 'Pile anniversaries').value, isFalse);
    expect(toggle(tester, 'Pile anniversaries').onChanged, isNull);

    await tester.tap(find.text('Turn on notifications'));
    await tester.pumpAndSettle();

    expect(deps.notifications.permissionRequests, 1);
    expect(find.text('Notifications are off'), findsNothing);
    expect(toggle(tester, 'Pile anniversaries').value, isTrue);
  });

  testWidgets('when the phone blocks them, opens the phone settings', (
    tester,
  ) async {
    deps.notifications.settings = const NotificationSettings(
      access: NotificationAccess.denied,
    );
    await pumpSettings(tester);

    await tester.tap(find.text('Open phone settings'));
    await tester.pump();

    expect(find.text('Your phone has them turned off'), findsOneWidget);
    expect(deps.notifications.settingsOpened, 1);
    expect(deps.notifications.permissionRequests, 0);
  });

  testWidgets('the debug Lifetime switch turns the paid limits on and off', (
    tester,
  ) async {
    await pumpSettings(tester);
    final toggle = find.byKey(DevEntitlementSwitch.switchKey);
    await tester.scrollUntilVisible(
      toggle,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable),
          )
          .first,
    );

    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(deps.entitlements.current, Entitlement.lifetime);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(deps.entitlements.current, Entitlement.free);
  });

  testWidgets('reads in Thai', (tester) async {
    await pumpSettings(tester, locale: const Locale('th'));

    expect(find.text('การตั้งค่า'), findsOneWidget);
    expect(find.text('ตีฆ้องเมื่ออ่านจบ'), findsOneWidget);
    expect(find.text('ฟังเสียงฆ้อง'), findsOneWidget);
  });

  group('theme', () {
    Future<void> showThemes(WidgetTester tester) async {
      await tester.scrollUntilVisible(
        find.byType(ThemePicker),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pump();
    }

    testWidgets('picks a theme', (tester) async {
      await pumpSettings(tester);
      await showThemes(tester);

      expect(
        tester.getSemantics(find.bySemanticsLabel('Paper')),
        isSemantics(isSelected: true, isButton: true),
      );

      await tester.tap(find.text('Rain'));
      await tester.pump();
      await tester.pump();

      expect(deps.themes.themeId, 'rain');
      expect(
        tester.getSemantics(find.bySemanticsLabel('Rain')),
        isSemantics(isSelected: true, isButton: true),
      );
    });

    testWidgets('a seasonal theme is locked out of season', (tester) async {
      await pumpSettings(tester);
      await showThemes(tester);

      expect(find.text('Free in December'), findsOneWidget);

      await tester.tap(find.text('Christmas'));
      await tester.pump();
      await tester.pump();

      expect(deps.themes.themeId, isNull);
      expect(
        find.text(
          'Christmas is free in December. Lifetime unlocks it all year.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('offers to make a theme, then to edit it', (tester) async {
      await pumpSettings(tester);
      await showThemes(tester);
      expect(find.bySemanticsLabel('Make your own'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^My theme')), findsNothing);

      deps.entitlements.setForDevelopment(Entitlement.lifetime);
      await deps.themes.saveCustomTheme(const CustomTheme());
      await tester.pump();
      await tester.pump();

      expect(find.bySemanticsLabel('Edit my theme'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('My theme')),
        isSemantics(isSelected: true, isButton: true),
      );
    });

    testWidgets('a made theme without Lifetime says what it needs', (
      tester,
    ) async {
      deps.themes.customTheme = const CustomTheme();
      await pumpSettings(tester);
      await showThemes(tester);

      expect(find.bySemanticsLabel('My theme, Needs Lifetime'), findsOneWidget);
    });

    testWidgets('Christmas is open in December', (tester) async {
      await pumpSettings(tester, now: DateTime(2026, 12, 16));
      await showThemes(tester);

      expect(find.text('Free in December'), findsNothing);

      await tester.tap(find.text('Christmas'));
      await tester.pump();

      expect(deps.themes.themeId, 'christmas');
    });
  });
}
