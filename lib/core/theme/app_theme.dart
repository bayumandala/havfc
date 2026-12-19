import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import '../constants/palette.dart';

class AppTheme {
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: HavColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: HavColors.sage,
        surface: HavColors.surface,
        primary: HavColors.ink,
        secondary: HavColors.sage,
        onSurface: HavColors.ink,
      ),
      fontFamily: 'Inter',
    );

    TextStyle jakarta(double size, FontWeight weight) => TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: size,
          fontWeight: weight,
          color: HavColors.ink,
          fontFeatures: const [ui.FontFeature.tabularFigures()],
        );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineLarge: jakarta(32, FontWeight.w700),
        headlineMedium: jakarta(26, FontWeight.w700),
        headlineSmall: jakarta(22, FontWeight.w600),
        titleLarge: jakarta(18, FontWeight.w600),
        titleMedium: jakarta(16, FontWeight.w600),
        titleSmall: jakarta(14, FontWeight.w600),
        bodyLarge: const TextStyle(
            fontFamily: 'Inter', fontSize: 15, color: HavColors.ink),
        bodyMedium: const TextStyle(
            fontFamily: 'Inter', fontSize: 13, color: HavColors.ink),
        bodySmall: const TextStyle(
            fontFamily: 'Inter', fontSize: 12, color: HavColors.inkSecondary),
        labelLarge: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: HavColors.ink),
        labelSmall: const TextStyle(
            fontFamily: 'Inter', fontSize: 11, color: HavColors.inkSecondary),
      ),
      cardTheme: CardThemeData(
        color: HavColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: HavColors.border, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: HavColors.background,
        foregroundColor: HavColors.ink,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: HavColors.ink,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: HavColors.surface,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: HavColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: HavColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: HavColors.sage, width: 1.5),
        ),
        labelStyle: const TextStyle(color: HavColors.inkSecondary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: HavColors.ink,
          foregroundColor: HavColors.background,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: HavColors.ink,
          side: const BorderSide(color: HavColors.border),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      dividerTheme: const DividerThemeData(color: HavColors.border, thickness: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: HavColors.surface,
        indicatorColor: HavColors.sage.withValues(alpha: 0.25),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w400,
            color: HavColors.ink,
          ),
        ),
      ),
    );
  }
}
