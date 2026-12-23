import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:book_shelved/core/data/photos/photo_folder.dart';
import 'package:book_shelved/core/data/watch_value.dart';
import 'package:book_shelved/core/themes/custom_theme.dart';
import 'package:book_shelved/core/themes/theme_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class PrefsThemeStore extends ThemeStore {
  new(this._prefs, this._photos);

  static const _themeKey = 'theme_id';
  static const _customKey = 'theme_custom';
  static const _announcedKey = 'theme_announced';

  static Future<PrefsThemeStore> load({required Directory documents}) async {
    final store = PrefsThemeStore(
      await SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(
          allowList: {_themeKey, _customKey, _announcedKey},
        ),
      ),
      PhotoFolder(Directory('${documents.path}/themes')),
    );
    await store._clearOldPhotos();
    return store;
  }

  final SharedPreferencesWithCache _prefs;
  final PhotoFolder _photos;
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
  CustomTheme? get customTheme =>
      CustomTheme.tryDecode(_prefs.getString(_customKey));

  @override
  Future<void> saveCustomTheme(CustomTheme theme, {Uint8List? photo}) async {
    if ((theme.photo, photo) case (final kept?, final bytes?)) {
      await _photos.write(kept.file, bytes);
    }
    await _prefs.setString(_customKey, theme.encode());
    await _prefs.setString(_themeKey, CustomTheme.id);
    _changes.add(CustomTheme.id);
    await _clearOldPhotos();
  }

  Future<void> _clearOldPhotos() async {
    if (_prefs.containsKey(_customKey) && customTheme == null) return;
    try {
      await _photos.keepOnly({?customTheme?.photo?.file});
    } on FileSystemException {
      return;
    }
  }

  @override
  Future<Uint8List?> readPhoto(String file) => _photos.read(file);

  @override
  bool announced(String key) =>
      _prefs.getStringList(_announcedKey)?.contains(key) ?? false;

  @override
  Future<void> markAnnounced(String key) => _prefs.setStringList(
    _announcedKey,
    {...?_prefs.getStringList(_announcedKey), key}.toList(),
  );
}
