/// Remembers the Light or Dark choice between runs.
abstract interface class ThemeRepository {
  Future<bool> loadIsDark();

  Future<void> saveIsDark(bool isDark);
}
