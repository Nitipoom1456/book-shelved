abstract base class ThemeStore {
  String? get themeId;

  Stream<String?> watchThemeId();

  Future<void> setThemeId(String id);

  bool announced(String key);

  Future<void> markAnnounced(String key);
}
