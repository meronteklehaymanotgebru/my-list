import 'package:flutter/material.dart';

import '../core/corners.dart';
import '../core/star_color.dart';

abstract final class AppTheme {
  // Stars: a deeper amber in light (3.1:1 on the screen), a bright one in dark
  static const Color _starLight = Color(0xFFC27C00);
  static const Color _starDark = Color(0xFFFFC107);

  // Light: a cream screen and deep teal for actions. The containers are the
  // soft cards: mist (secondary) and peach (tertiary). The primary container
  // is the dark teal hero card. Amber (secondary) is for key actions on dark
  // surfaces, always with dark text.
  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF1D4E5F),
    onPrimary: Color(0xFFFFF8EC),
    primaryContainer: Color(0xFF1D4E5F),
    onPrimaryContainer: Color(0xFFFFF8EC),
    secondary: Color(0xFFF29F38),
    onSecondary: Color(0xFF1F2A2E),
    secondaryContainer: Color(0xFFE1ECEE),
    onSecondaryContainer: Color(0xFF1B2A2F),
    tertiary: Color(0xFF3E6A8A),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFFCE6D4),
    onTertiaryContainer: Color(0xFF1B2A2F),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF9DEDC),
    onErrorContainer: Color(0xFF410E0B),
    surface: Color(0xFFFBF5EA),
    onSurface: Color(0xFF1B2A2F),
    onSurfaceVariant: Color(0xFF4A5A60),
    outline: Color(0xFF6B7B80),
    outlineVariant: Color(0xFFD8CDB9),
    inverseSurface: Color(0xFF1B2A2F),
    onInverseSurface: Color(0xFFFBF5EA),
    inversePrimary: Color(0xFF8CCADB),
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFFFFCF5),
    surfaceContainer: Color(0xFFF4ECDD),
    surfaceContainerHigh: Color(0xFFF1E8D6),
    surfaceContainerHighest: Color(0xFFECE1CC),
  );

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF8CCADB),
    onPrimary: Color(0xFF0B2A35),
    primaryContainer: Color(0xFF1D4E5F),
    onPrimaryContainer: Color(0xFFFFF8EC),
    secondary: Color(0xFFF5B25A),
    onSecondary: Color(0xFF1F2A2E),
    secondaryContainer: Color(0xFF1B2D34),
    onSecondaryContainer: Color(0xFFE6EEF0),
    tertiary: Color(0xFF9CC3DF),
    onTertiary: Color(0xFF0B2A35),
    tertiaryContainer: Color(0xFF2A2420),
    onTertiaryContainer: Color(0xFFE6EEF0),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF0F1B20),
    onSurface: Color(0xFFE6EEF0),
    onSurfaceVariant: Color(0xFFA9BBC0),
    outline: Color(0xFF6C8187),
    outlineVariant: Color(0xFF33474E),
    inverseSurface: Color(0xFFE6EEF0),
    onInverseSurface: Color(0xFF0F1B20),
    inversePrimary: Color(0xFF1D4E5F),
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: Color(0xFF0A1317),
    surfaceContainerLow: Color(0xFF142329),
    surfaceContainer: Color(0xFF182A31),
    surfaceContainerHigh: Color(0xFF1E323A),
    surfaceContainerHighest: Color(0xFF253B44),
  );

  static ThemeData get light => _build(_lightScheme);
  static ThemeData get dark => _build(_darkScheme);

  static ThemeData _build(ColorScheme colorScheme) {
    final isLight = colorScheme.brightness == Brightness.light;
    final base = ThemeData(useMaterial3: true, colorScheme: colorScheme);

    return base.copyWith(
      textTheme: _withNunitoHeadings(base.textTheme),
      scaffoldBackgroundColor: colorScheme.surface,
      extensions: [StarColor(isLight ? _starLight : _starDark)],
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      dividerTheme: DividerThemeData(color: colorScheme.outlineVariant),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        shape: const CircleBorder(),
      ),
      // A filled pill marks the open tab: dark teal in light, bright teal in
      // dark. The label is bold too, so colour is not the only sign.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surfaceContainer,
        elevation: 0,
        indicatorColor: colorScheme.primary,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? colorScheme.onPrimary
                : colorScheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? colorScheme.onSurface
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      dialogTheme: const DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(Corners.lg)),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Corners.lg)),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(Corners.md)),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: colorScheme.outline),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(Corners.md)),
        ),
      ),
    );
  }

  /// Headings and titles use Nunito. It is one variable font, so the weight is
  /// an axis. Body text keeps the default font, and task text is Patrick Hand.
  static TextTheme _withNunitoHeadings(TextTheme text) {
    TextStyle? nunito(TextStyle? style) => style?.copyWith(
      fontFamily: 'Nunito',
      fontWeight: FontWeight.w700,
      fontVariations: [FontVariation.weight(700)],
    );
    return text.copyWith(
      displayLarge: nunito(text.displayLarge),
      displayMedium: nunito(text.displayMedium),
      displaySmall: nunito(text.displaySmall),
      headlineLarge: nunito(text.headlineLarge),
      headlineMedium: nunito(text.headlineMedium),
      headlineSmall: nunito(text.headlineSmall),
      titleLarge: nunito(text.titleLarge),
      titleMedium: nunito(text.titleMedium),
      titleSmall: nunito(text.titleSmall),
    );
  }
}
