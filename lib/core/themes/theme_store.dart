import 'dart:typed_data';

import 'package:book_shelved/core/themes/custom_theme.dart';

abstract base class ThemeStore {
  String? get themeId;

  Stream<String?> watchThemeId();

  Future<void> setThemeId(String id);

  CustomTheme? get customTheme;

  Future<void> saveCustomTheme(CustomTheme theme, {Uint8List? photo});

  Future<Uint8List?> readPhoto(String file);

  bool announced(String key);

  Future<void> markAnnounced(String key);
}
