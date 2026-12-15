import 'dart:async';

import 'package:book_shelved/core/data/watch_value.dart';
import 'package:book_shelved/core/themes/theme_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class PrefsThemeStore extends ThemeStore {
  new(this._prefs);

  static const _themeKey = 'theme_id';
  static const _announcedKey = 'theme_announced';

  static Future<PrefsThemeStore> load() async => PrefsThemeStore(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {_themeKey, _announcedKey},
      ),
    ),
  );

  final SharedPreferencesWithCache _prefs;
  final _changes = StreamController<String?>.broadcast();

  @override
  String? get themeId => _prefs.getString(_themeKey);

  @override
  Stream<String?> watchThemeId() => watchValue(() => themeId, _changes.stream);

  @override
  Future<void> setThemeId(String id) async {
    await _prefs.setString(_themeKey, id);
    _changes.add(id);
  }

  @override
  bool announced(String key) =>
      _prefs.getStringList(_announcedKey)?.contains(key) ?? false;

  @override
  Future<void> markAnnounced(String key) => _prefs.setStringList(
    _announcedKey,
    {...?_prefs.getStringList(_announcedKey), key}.toList(),
  );
}
