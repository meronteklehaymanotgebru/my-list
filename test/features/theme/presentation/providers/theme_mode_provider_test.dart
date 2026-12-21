import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todo_list/features/theme/presentation/providers/theme_mode_provider.dart';

void main() {
  test('starts on Light, and keeps whichever the user picks', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);

    expect(c.read(themeModeProvider), ThemeMode.light);
    c.read(themeModeProvider.notifier).select(ThemeMode.dark);
    expect(c.read(themeModeProvider), ThemeMode.dark);
    c.read(themeModeProvider.notifier).select(ThemeMode.light);
    expect(c.read(themeModeProvider), ThemeMode.light);
  });
}
