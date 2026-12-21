abstract interface class ThemeRepository {
  Future<bool> loadIsDark();

  Future<void> saveIsDark(bool isDark);
}
