import 'package:book_shelved/core/themes/prefs_theme_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  test('has no theme until one is chosen', () async {
    final store = await PrefsThemeStore.load();

    expect(store.themeId, isNull);
  });

  test('keeps the chosen theme across launches', () async {
    final store = await PrefsThemeStore.load();
    final changes = store.watchThemeId().take(2).toList();

    await store.setThemeId('rain');

    expect(await changes, [null, 'rain']);
    expect((await PrefsThemeStore.load()).themeId, 'rain');
  });

  test('remembers each dismissed announcement', () async {
    final store = await PrefsThemeStore.load();

    await store.markAnnounced('christmas-2026');
    await store.markAnnounced('christmas-2027');

    final reloaded = await PrefsThemeStore.load();
    expect(reloaded.announced('christmas-2026'), isTrue);
    expect(reloaded.announced('christmas-2027'), isTrue);
    expect(reloaded.announced('christmas-2028'), isFalse);
  });
}
