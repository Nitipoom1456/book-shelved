import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/entitlement/local_entitlement_service.dart';
import 'package:book_shelved/core/themes/custom_theme.dart';
import 'package:book_shelved/core/themes/theme_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_dependencies.dart';

void main() {
  late FakeThemeStore store;
  late LocalEntitlementService entitlements;

  final december = DateTime(2026, 12, 16);
  final january = DateTime(2027, 1, 5);

  setUp(() {
    store = FakeThemeStore();
    entitlements = LocalEntitlementService();
  });

  ThemeCubit cubit(DateTime now) =>
      ThemeCubit(store, entitlements, now: () => now);

  test('starts on Paper', () {
    expect(cubit(january).state.active, AppTheme.paper);
  });

  test('starts on the saved theme', () {
    store.themeId = 'rain';

    expect(cubit(january).state.active, AppTheme.rain);
  });

  test('an unknown saved theme falls back to Paper', () {
    store.themeId = 'gone';

    expect(cubit(january).state.active, AppTheme.paper);
  });

  blocTest<ThemeCubit, ThemeState>(
    'saves the chosen theme and applies it',
    build: () => cubit(january),
    act: (cubit) => cubit.choose(AppTheme.dusk),
    expect: () => [
      ThemeState(active: AppTheme.dusk, locked: {AppTheme.christmas}),
    ],
    verify: (_) => expect(store.themeId, 'dusk'),
  );

  test('Christmas is free in December', () {
    expect(cubit(december).state.locked, isEmpty);
  });

  blocTest<ThemeCubit, ThemeState>(
    'a free user cannot pick Christmas outside December',
    build: () => cubit(january),
    act: (cubit) async => expect(await cubit.choose(AppTheme.christmas), false),
    expect: () => <ThemeState>[],
    verify: (_) => expect(store.themeId, isNull),
  );

  test(
    'a saved Christmas shows Paper after December, and keeps the choice',
    () {
      store.themeId = 'christmas';

      final state = cubit(january).state;

      expect(state.active, AppTheme.paper);
      expect(store.themeId, 'christmas');
    },
  );

  blocTest<ThemeCubit, ThemeState>(
    'Lifetime unlocks Christmas all year',
    build: () {
      store.themeId = 'christmas';
      return cubit(january);
    },
    act: (_) => entitlements.setForDevelopment(Entitlement.lifetime),
    expect: () => [ThemeState(active: AppTheme.christmas)],
  );

  group('a made theme', () {
    const mix = CustomTheme(scene: ThemeScene.snow, paletteId: 'dusk');

    test('with Lifetime it is saved and turned on', () async {
      entitlements.setForDevelopment(Entitlement.lifetime);
      final themes = cubit(january);

      expect(await themes.saveCustom(mix), isTrue);
      await pumpEventQueue();

      expect(store.customTheme, mix);
      expect(themes.state.active.id, CustomTheme.id);
      expect(themes.state.custom, same(themes.state.active));
    });

    test('saving it again while it is on changes the app', () async {
      entitlements.setForDevelopment(Entitlement.lifetime);
      final themes = cubit(january);
      await themes.saveCustom(mix);
      await pumpEventQueue();
      final before = themes.state.active;

      await themes.saveCustom(mix.copyWith(paletteId: 'christmas'));
      await pumpEventQueue();

      expect(themes.state.active, isNot(before));
      expect(themes.state.active.palette, AppTheme.christmas.palette);
    });

    test('a free user saves nothing until Lifetime arrives', () async {
      const photo = ThemePhoto(file: 'a.png', dominant: 0, lightest: []);
      const theme = CustomTheme(photo: photo);
      store.themeId = 'rain';
      final themes = cubit(january);

      expect(await themes.saveCustom(theme, photo: Uint8List(1)), isFalse);
      await pumpEventQueue();
      expect(store.customTheme, isNull);
      expect(themes.state.active, AppTheme.rain);

      entitlements.setForDevelopment(Entitlement.lifetime);
      await pumpEventQueue();
      expect(store.customTheme, theme);
      expect(store.photos.keys, ['a.png']);
      expect(themes.state.active.id, CustomTheme.id);
    });

    test('leaving the paywall drops the wish', () async {
      final themes = cubit(january);
      await themes.saveCustom(mix);
      themes.forgetWanted();

      entitlements.setForDevelopment(Entitlement.lifetime);
      await pumpEventQueue();

      expect(store.customTheme, isNull);
      expect(themes.state.active, AppTheme.paper);
    });

    test('without Lifetime it is locked, kept, and Paper shows', () async {
      store
        ..customTheme = mix
        ..themeId = CustomTheme.id;
      final themes = cubit(january);

      expect(themes.state.active, AppTheme.paper);
      expect(themes.state.locked, contains(themes.state.custom));
      expect(await themes.choose(themes.state.custom!), isFalse);

      entitlements.setForDevelopment(Entitlement.lifetime);
      await pumpEventQueue();
      expect(themes.state.active, same(themes.state.custom));
      expect(themes.state.locked, isEmpty);
    });

    test('a broken one falls back to Paper', () {
      entitlements.setForDevelopment(Entitlement.lifetime);
      store.themeId = CustomTheme.id;

      expect(cubit(january).state.active, AppTheme.paper);
    });
  });

  group('seasonal card', () {
    setUp(() => store.announceSeasons = true);

    test('announces Christmas in December', () {
      expect(cubit(december).state.announce, AppTheme.christmas);
    });

    test('stays quiet outside the season', () {
      expect(cubit(january).state.announce, isNull);
    });

    test('stays quiet when Christmas is already on', () {
      store.themeId = 'christmas';

      expect(cubit(december).state.announce, isNull);
    });

    blocTest<ThemeCubit, ThemeState>(
      'is gone for the rest of the season once dismissed',
      build: () => cubit(december),
      act: (cubit) => cubit.dismissAnnouncement(),
      expect: () => [const ThemeState(active: AppTheme.paper)],
      verify: (_) {
        expect(store.seen, {'christmas-2026'});
        expect(cubit(december).state.announce, isNull);
        expect(cubit(DateTime(2027, 12, 2)).state.announce, AppTheme.christmas);
      },
    );

    blocTest<ThemeCubit, ThemeState>(
      'picking the theme in Settings counts as seeing the card',
      build: () => cubit(december),
      act: (cubit) async {
        await cubit.choose(AppTheme.christmas);
        await cubit.choose(AppTheme.paper);
      },
      verify: (cubit) {
        expect(cubit.state.active, AppTheme.paper);
        expect(cubit.state.announce, isNull);
      },
    );

    blocTest<ThemeCubit, ThemeState>(
      'Use it switches to the theme and closes the card',
      build: () => cubit(december),
      act: (cubit) => cubit.useAnnounced(),
      expect: () => [
        const ThemeState(active: AppTheme.paper),
        ThemeState(active: AppTheme.christmas),
      ],
      verify: (_) => expect(store.themeId, 'christmas'),
    );
  });
}
