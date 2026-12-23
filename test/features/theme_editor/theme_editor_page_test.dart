import 'package:book_shelved/app.dart';
import 'package:book_shelved/core/auth/account.dart';
import 'package:book_shelved/core/data/book.dart';
import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/design_system/tokens/app_colors.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/l10n/l10n.dart';
import 'package:book_shelved/core/themes/custom_theme.dart';
import 'package:book_shelved/core/themes/theme_cubit.dart';
import 'package:book_shelved/features/paywall/paywall_page.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:book_shelved/features/settings/settings_page.dart';
import 'package:book_shelved/features/theme_editor/theme_editor_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

const _photo = ThemePhoto(
  file: 'new.png',
  dominant: 0xFF336699,
  lightest: [0xFF88AACC],
);

void main() {
  late AppDependencies deps;

  setUp(() {
    deps = AppDependencies();
    deps.shop.isOpen = true;
    deps.auth
      ..providers = SignInProvider.values.toSet()
      ..user = const Account(id: 'u1', providers: {SignInProvider.apple});
    when(() => deps.books.booksWithStatus({BookStatus.dong}))
        .thenAnswer((_) async => [storedBook(const NewBook(title: 'Dune'))]);
    when(() => deps.covers.pick(CoverPhotoSource.gallery))
        .thenAnswer((_) async => '/picked.jpg');
  });

  void calm(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  Future<void> tap(WidgetTester tester, Pattern label) async {
    final target = find.bySemanticsLabel(label).last;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  AppColors editorColors(WidgetTester tester) => AppColors.of(
    tester.element(
      find.descendant(
        of: find.byType(ThemeEditorPage),
        matching: find.byType(Scaffold),
      ),
    ),
  );

  group('in the app', () {
    Future<void> openFromSettings(WidgetTester tester) async {
      calm(tester);
      await tester.pumpWidget(App(repositories: deps.providers));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/settings');
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Make your own'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tap(tester, 'Make your own');
    }

    testWidgets('previews a mix, then uses it', (tester) async {
      deps.entitlements.setForDevelopment(Entitlement.lifetime);
      await openFromSettings(tester);

      await tap(tester, 'Snow');
      await tap(tester, 'Dusk');
      expect(editorColors(tester), same(AppColors.dusk));
      expect(deps.themes.customTheme, isNull);

      await tap(tester, 'Use this theme');

      expect(find.byType(SettingsPage), findsOneWidget);
      expect(
        deps.themes.customTheme,
        const CustomTheme(scene: ThemeScene.snow, paletteId: 'dusk'),
      );
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.darkTheme?.extension<AppColors>(), same(AppColors.dusk));
    });

    testWidgets('a free user pays first, and the theme is on after that', (
      tester,
    ) async {
      await openFromSettings(tester);
      await tap(tester, 'Snow');
      await tap(tester, 'Use this theme with Lifetime');
      expect(find.byType(PaywallPage), findsOneWidget);
      expect(find.text('Themes you make yourself'), findsOneWidget);
      expect(deps.themes.themeId, isNull);

      await tester.tap(find.text('Get Lifetime · ฿399.00'));
      await tester.pumpAndSettle();

      expect(find.byType(PilePage), findsOneWidget);
      expect(deps.themes.customTheme?.scene, ThemeScene.snow);
      expect(deps.themes.themeId, CustomTheme.id);
    });

    testWidgets('leaving the paywall comes back to the same mix', (
      tester,
    ) async {
      await openFromSettings(tester);
      await tap(tester, 'Dusk');
      await tap(tester, 'Use this theme with Lifetime');
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(ThemeEditorPage), findsOneWidget);
      expect(editorColors(tester), same(AppColors.dusk));

      deps.entitlements.setForDevelopment(Entitlement.lifetime);
      await tester.pumpAndSettle();
      expect(deps.themes.customTheme, isNull);
      expect(find.text('Use this theme'), findsOneWidget);
    });
  });

  group('alone', () {
    Future<void> show(
      WidgetTester tester, {
      Locale locale = const Locale('en'),
    }) async {
      calm(tester);
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: deps.providers,
          child: BlocProvider(
            create: (_) => ThemeCubit(deps.themes, deps.entitlements),
            child: MaterialApp(
              theme: AppTheme.light(),
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: ThemeEditorPage(
                makePhoto: (_) async => (photo: _photo, png: Uint8List(0)),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    FilledButton save(WidgetTester tester) =>
        tester.widget(find.byType(FilledButton));

    testWidgets('a photo brings its colors, and the slider turns the accent', (
      tester,
    ) async {
      deps.entitlements.setForDevelopment(Entitlement.lifetime);
      await show(tester);
      await tester.tap(find.text('Photo'));
      await tester.pumpAndSettle();
      expect(save(tester).onPressed, isNull);
      expect(find.byType(Slider), findsNothing);

      await tester.tap(find.text('Choose a photo'));
      await tester.pumpAndSettle();
      final before = editorColors(tester);
      expect(before, isNot(same(AppColors.rain)));
      expect(find.text('Change photo'), findsOneWidget);
      expect(save(tester).onPressed, isNotNull);

      await tester.drag(find.byType(Slider), const Offset(120, 0));
      await tester.pumpAndSettle();
      final after = editorColors(tester);
      expect(after.accentPrimary, isNot(before.accentPrimary));
      expect(after.bgCanvas, before.bgCanvas);
    });

    testWidgets('the status bar icons follow the previewed colors', (
      tester,
    ) async {
      Future<Brightness?> icons() async {
        await tester.pumpAndSettle();
        return SystemChrome.latestStyle?.statusBarIconBrightness;
      }

      await show(tester);
      expect(await icons(), Brightness.light);

      await tap(tester, 'Paper');
      expect(await icons(), Brightness.dark);
    });

    testWidgets('says when photos are not allowed', (tester) async {
      when(() => deps.covers.pick(CoverPhotoSource.gallery))
          .thenThrow(const CoverPhotoAccessDenied(CoverPhotoSource.gallery));
      await show(tester);
      await tester.tap(find.text('Photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose a photo'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Photo access is off'), findsOneWidget);
    });

    for (final size in const [Size(320, 568), Size(568, 320)]) {
      for (final locale in const [Locale('en'), Locale('th')]) {
        testWidgets('fits $size with large text ($locale)', (tester) async {
          tester.view
            ..physicalSize = size
            ..devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.reset);
          deps.themes.customTheme = const CustomTheme(photo: _photo);
          deps.themes.photos['new.png'] = Uint8List(0);

          await show(tester, locale: locale);
          expect(tester.takeException(), isNull);
          expect(find.byType(FilledButton).hitTestable(), findsOneWidget);

          final mix = find.text(locale.languageCode == 'th' ? 'ผสมเอง' : 'Mix');
          await tester.ensureVisible(mix);
          await tester.tap(mix);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('every control is big enough to tap', (tester) async {
      deps.themes.customTheme = const CustomTheme(photo: _photo);
      await show(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await tester.tap(find.text('Mix'));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
  });
}
