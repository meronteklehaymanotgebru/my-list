import 'package:flutter/material.dart';

/// The app's look. This is the only file that names a colour: everything else
/// reads from `Theme.of(context).colorScheme`, like CSS variables.
///
/// "Calm Teal": a single seed colour from which Material 3 builds a full,
/// accessible light and dark palette.
abstract final class AppTheme {
  static const Color _seed = Color(0xFF00796B);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        scrolledUnderElevation: 0,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
