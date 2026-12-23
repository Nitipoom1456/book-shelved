import 'dart:io';
import 'dart:typed_data';

import 'package:book_shelved/core/themes/custom_theme.dart';
import 'package:book_shelved/core/themes/prefs_theme_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory documents;

  setUp(() {
    documents = Directory.systemTemp.createTempSync('themes');
    addTearDown(() => documents.deleteSync(recursive: true));
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  CustomTheme withPhoto(String file) => CustomTheme(
    photo: ThemePhoto(
      file: file,
      dominant: 0xFF336699,
      lightest: const [0xFF88AACC],
    ),
  );

  List<String> files() => [
    for (final file in Directory('${documents.path}/themes').listSync())
      file.uri.pathSegments.last,
  ];

  test('a made theme becomes the chosen one and survives a launch', () async {
    final store = await PrefsThemeStore.load(documents: documents);
    const theme = CustomTheme(scene: ThemeScene.snow, paletteId: 'dusk');
    final changes = store.watchThemeId().take(2).toList();

    await store.saveCustomTheme(theme);

    expect(await changes, [null, CustomTheme.id]);
    final reloaded = await PrefsThemeStore.load(documents: documents);
    expect(reloaded.themeId, CustomTheme.id);
    expect(reloaded.customTheme, theme);
  });

  test('saving again tells the app, though the id is the same', () async {
    final store = await PrefsThemeStore.load(documents: documents);
    await store.saveCustomTheme(const CustomTheme());
    final change = store.watchThemeId().skip(1).first;

    await store.saveCustomTheme(const CustomTheme(scene: ThemeScene.rain));

    expect(await change, CustomTheme.id);
  });

  test('a new photo replaces the old one', () async {
    final store = await PrefsThemeStore.load(documents: documents);
    await store.saveCustomTheme(withPhoto('a.png'), photo: Uint8List(3));
    await store.saveCustomTheme(withPhoto('b.png'), photo: Uint8List(4));

    expect(files(), ['b.png']);
    expect(await store.readPhoto('b.png'), hasLength(4));
    expect(await store.readPhoto('a.png'), isNull);
  });

  test('only an accent change keeps the photo', () async {
    final store = await PrefsThemeStore.load(documents: documents);
    await store.saveCustomTheme(withPhoto('a.png'), photo: Uint8List(3));
    await store.saveCustomTheme(withPhoto('a.png').copyWith(accentShift: 20));

    final reloaded = await PrefsThemeStore.load(documents: documents);
    expect(await reloaded.readPhoto('a.png'), hasLength(3));
    expect(reloaded.customTheme?.accentShift, 20);
  });

  test('choosing a preset keeps the made theme and its photo', () async {
    final store = await PrefsThemeStore.load(documents: documents);
    await store.saveCustomTheme(withPhoto('a.png'), photo: Uint8List(3));
    await store.setThemeId('rain');

    final reloaded = await PrefsThemeStore.load(documents: documents);
    expect(reloaded.customTheme, withPhoto('a.png'));
    expect(files(), ['a.png']);
  });

  test('has no theme until one is chosen', () async {
    final store = await PrefsThemeStore.load(documents: documents);

    expect(store.themeId, isNull);
  });

  test('keeps the chosen theme across launches', () async {
    final store = await PrefsThemeStore.load(documents: documents);
    final changes = store.watchThemeId().take(2).toList();

    await store.setThemeId('rain');

    expect(await changes, [null, 'rain']);
    expect((await PrefsThemeStore.load(documents: documents)).themeId, 'rain');
  });

  test('remembers each dismissed announcement', () async {
    final store = await PrefsThemeStore.load(documents: documents);

    await store.markAnnounced('christmas-2026');
    await store.markAnnounced('christmas-2027');

    final reloaded = await PrefsThemeStore.load(documents: documents);
    expect(reloaded.announced('christmas-2026'), isTrue);
    expect(reloaded.announced('christmas-2027'), isTrue);
    expect(reloaded.announced('christmas-2028'), isFalse);
  });
}
