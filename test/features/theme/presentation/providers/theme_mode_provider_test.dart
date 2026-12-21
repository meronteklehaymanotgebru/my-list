import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/theme/presentation/providers/theme_mode_provider.dart';

import '../../../../support/in_memory_theme_repository.dart';

ProviderContainer _container(
  InMemoryThemeRepository repo, {
  ThemeMode saved = ThemeMode.light,
}) {
  final c = ProviderContainer(
    overrides: [
      themeRepositoryProvider.overrideWithValue(repo),
      savedThemeModeProvider.overrideWithValue(saved),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('starts on Light, and keeps whichever the user picks', () {
    final c = _container(InMemoryThemeRepository());

    expect(c.read(themeModeProvider), ThemeMode.light);
    c.read(themeModeProvider.notifier).select(ThemeMode.dark);
    expect(c.read(themeModeProvider), ThemeMode.dark);
    c.read(themeModeProvider.notifier).select(ThemeMode.light);
    expect(c.read(themeModeProvider), ThemeMode.light);
  });

  test('starts on the look that was saved last time', () {
    final c = _container(InMemoryThemeRepository(), saved: ThemeMode.dark);
    expect(c.read(themeModeProvider), ThemeMode.dark);
  });

  test('each choice is saved', () {
    final repo = InMemoryThemeRepository();
    final c = _container(repo);

    c.read(themeModeProvider.notifier).select(ThemeMode.dark);
    expect(repo.isDark, isTrue);
    c.read(themeModeProvider.notifier).select(ThemeMode.light);
    expect(repo.isDark, isFalse);
  });
}
