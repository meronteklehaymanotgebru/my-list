import 'package:todo_list/features/theme/domain/theme_repository.dart';

/// A stand-in for the database in tests.
class InMemoryThemeRepository implements ThemeRepository {
  InMemoryThemeRepository({this.isDark = false});

  bool isDark;

  @override
  Future<bool> loadIsDark() async => isDark;

  @override
  Future<void> saveIsDark(bool isDark) async => this.isDark = isDark;
}
