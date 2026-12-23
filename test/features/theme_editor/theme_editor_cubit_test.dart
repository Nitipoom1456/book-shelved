import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:book_shelved/core/data/covers/cover_photo_store.dart';
import 'package:book_shelved/core/design_system/app_theme.dart';
import 'package:book_shelved/core/entitlement/entitlement.dart';
import 'package:book_shelved/core/themes/custom_theme.dart';
import 'package:book_shelved/core/themes/theme_cubit.dart';
import 'package:book_shelved/core/themes/theme_photo_maker.dart';
import 'package:book_shelved/features/theme_editor/theme_editor_cubit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_dependencies.dart';

const _photo = ThemePhoto(
  file: 'new.png',
  dominant: 0xFF336699,
  lightest: [0xFF88AACC],
);
const _saved = ThemePhoto(file: 'old.png', dominant: 0xFF993333, lightest: []);

void main() {
  late AppDependencies deps;
  late ThemeCubit themes;
  MadeThemePhoto? made;

  setUp(() {
    deps = AppDependencies();
    deps.entitlements.setForDevelopment(Entitlement.lifetime);
    made = (photo: _photo, png: Uint8List(7));
    when(() => deps.covers.pick(CoverPhotoSource.gallery))
        .thenAnswer((_) async => '/picked.jpg');
  });

  ThemeEditorCubit editor() {
    themes = ThemeCubit(deps.themes, deps.entitlements);
    addTearDown(themes.close);
    return ThemeEditorCubit(
      themes: themes,
      store: deps.themes,
      photos: deps.covers,
      books: deps.books,
      makePhoto: (_) async => made,
    );
  }

  blocTest<ThemeEditorCubit, ThemeEditorState>(
    'mixes a background and colors without touching the saved theme',
    build: editor,
    act: (cubit) => cubit
      ..setScene(ThemeScene.dust)
      ..setPalette('dusk'),
    verify: (cubit) {
      expect(cubit.preview.palette, AppTheme.dusk.palette);
      expect(cubit.state.theme.scene, ThemeScene.dust);
      expect(deps.themes.customTheme, isNull);
      expect(deps.themes.themeId, isNull);
    },
  );

  blocTest<ThemeEditorCubit, ThemeEditorState>(
    'opens on the saved theme',
    setUp: () => deps.themes.customTheme = const CustomTheme(
      photo: _saved,
      accentShift: 25,
    ),
    build: editor,
    verify: (cubit) {
      expect(cubit.state.mode, ThemeEditorMode.photo);
      expect(cubit.state.theme.accentShift, 25);
    },
  );

  blocTest<ThemeEditorCubit, ThemeEditorState>(
    'photo mode saves only once there is a photo',
    build: editor,
    act: (cubit) async {
      cubit.setMode(ThemeEditorMode.photo);
      expect(cubit.state.canSave, isFalse);
      expect(await cubit.save(), isNull);
      await cubit.pickPhoto();
      cubit.nudgeAccent(30);
      expect(await cubit.save(), ThemeEditorOutcome.saved);
    },
    verify: (_) {
      expect(
        deps.themes.customTheme,
        const CustomTheme(photo: _photo, accentShift: 30),
      );
      expect(deps.themes.photos.keys, ['new.png']);
    },
  );

  blocTest<ThemeEditorCubit, ThemeEditorState>(
    'a new photo starts with its own accent',
    setUp: () => deps.themes.customTheme = const CustomTheme(
      photo: _saved,
      accentShift: 25,
    ),
    build: editor,
    act: (cubit) => cubit.pickPhoto(),
    verify: (cubit) {
      expect(cubit.state.draft.photo, _photo);
      expect(cubit.state.draft.accentShift, 0);
    },
  );

  blocTest<ThemeEditorCubit, ThemeEditorState>(
    'the photo waits in the editor while the mix is saved without it',
    build: editor,
    act: (cubit) async {
      await cubit.pickPhoto();
      cubit.setMode(ThemeEditorMode.mix);
      await cubit.save();
    },
    verify: (cubit) {
      expect(deps.themes.customTheme, const CustomTheme());
      expect(deps.themes.photos, isEmpty);
      expect(cubit.state.draft.photo, _photo);
    },
  );

  for (final (name, stub, problem) in <(String, void Function(), Object?)>[
    ('closing the library', () => _pick(deps, () async => null), null),
    (
      'no access',
      () => _pick(
        deps,
        () async =>
            throw const CoverPhotoAccessDenied(CoverPhotoSource.gallery),
      ),
      ThemeEditorProblem.denied,
    ),
    (
      'a broken library',
      () => _pick(deps, () async => throw PlatformException(code: 'x')),
      ThemeEditorProblem.unreadable,
    ),
    (
      'a file that is no photo',
      () => made = null,
      ThemeEditorProblem.unreadable,
    ),
  ]) {
    blocTest<ThemeEditorCubit, ThemeEditorState>(
      '$name keeps the photo it had',
      setUp: () {
        deps.themes.customTheme = const CustomTheme(photo: _saved);
        stub();
      },
      build: editor,
      act: (cubit) => cubit.pickPhoto(),
      verify: (cubit) {
        expect(cubit.state.problem, problem);
        expect(cubit.state.busy, isFalse);
        expect(cubit.state.draft.photo, _saved);
      },
    );
  }

  blocTest<ThemeEditorCubit, ThemeEditorState>(
    'a failed save says so and can be tried again',
    setUp: () => deps.themes.saveError = Exception('disk full'),
    build: editor,
    act: (cubit) async {
      expect(await cubit.save(), ThemeEditorOutcome.failed);
      expect(cubit.state.problem, ThemeEditorProblem.notSaved);
      deps.themes.saveError = null;
      expect(await cubit.save(), ThemeEditorOutcome.saved);
    },
    verify: (cubit) => expect(cubit.state.problem, isNull),
  );

  test('closing the editor while a photo loads is safe', () async {
    final picking = Completer<String?>();
    _pick(deps, () => picking.future);
    final cubit = editor();
    final done = cubit.pickPhoto();
    await cubit.close();
    picking.complete('/picked.jpg');

    await done;
  });
}

void _pick(AppDependencies deps, Future<String?> Function() answer) =>
    when(() => deps.covers.pick(CoverPhotoSource.gallery))
        .thenAnswer((_) => answer());
