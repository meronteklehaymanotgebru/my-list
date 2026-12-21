import 'package:flutter/material.dart';

import '../core/star_color.dart';

/// The app's look. The only file that names a colour.
abstract final class AppTheme {
  static const Color _seed = Color(0xFF00796B);

  // Stars: a deeper amber in light (3.2:1 on the screen), a bright one in dark
  static const Color _starLight = Color(0xFFC27C00);
  static const Color _starDark = Color(0xFFFFC107);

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
      extensions: [
        StarColor(brightness == Brightness.light ? _starLight : _starDark),
      ],
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        shape: const CircleBorder(),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
