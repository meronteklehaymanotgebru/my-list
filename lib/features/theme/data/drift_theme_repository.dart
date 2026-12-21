import '../../../core/database/app_database.dart';
import '../domain/theme_repository.dart';

/// Keeps the choice in the settings table. Light is the default.
class DriftThemeRepository implements ThemeRepository {
  DriftThemeRepository(this._db);

  static const _key = 'theme_mode';

  final AppDatabase _db;

  @override
  Future<bool> loadIsDark() async {
    final row = await (_db.select(
      _db.settings,
    )..where((s) => s.key.equals(_key))).getSingleOrNull();
    return row?.value == 'dark';
  }

  @override
  Future<void> saveIsDark(bool isDark) async {
    await _db
        .into(_db.settings)
        .insertOnConflictUpdate(
          SettingsCompanion.insert(key: _key, value: isDark ? 'dark' : 'light'),
        );
  }
}
