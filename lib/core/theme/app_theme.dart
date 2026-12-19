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

    TextStyle jakarta(double size, FontWeight weight, [double tracking = 0]) =>
        TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: size,
          fontWeight: weight,
          letterSpacing: tracking,
          color: HavColors.ink,
          fontFeatures: const [ui.FontFeature.tabularFigures()],
        );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineLarge: jakarta(32, FontWeight.w700, -0.6),
        headlineMedium: jakarta(26, FontWeight.w700, -0.4),
        headlineSmall: jakarta(22, FontWeight.w600, -0.2),
        titleLarge: jakarta(18, FontWeight.w600),
        titleMedium: jakarta(16, FontWeight.w600),
        titleSmall: jakarta(14, FontWeight.w600),
        bodyLarge: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 15,
          color: HavColors.ink,
        ),
        bodyMedium: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          color: HavColors.ink,
        ),
        bodySmall: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          color: HavColors.inkSecondary,
        ),
        labelLarge: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: HavColors.ink,
        ),
        labelSmall: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: HavColors.inkSecondary,
        ),
      ),
      cardTheme: CardThemeData(
        color: HavColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: HavColors.border, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: HavColors.background,
        foregroundColor: HavColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: HavColors.borderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: HavColors.borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: HavColors.ink, width: 1.6),
        ),
        labelStyle: const TextStyle(color: HavColors.inkSecondary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: HavColors.ink,
          foregroundColor: HavColors.background,
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: HavColors.ink,
          side: const BorderSide(color: HavColors.borderStrong),
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: HavColors.ink,
        foregroundColor: HavColors.background,
        elevation: 0,
        focusElevation: 0,
        highlightElevation: 0,
        shape: StadiumBorder(),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: HavColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      dividerTheme: const DividerThemeData(
        color: HavColors.border,
        thickness: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: HavColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 76,
        indicatorColor: HavColors.sage,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? HavColors.ink
                : HavColors.background,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? HavColors.sage
                : HavColors.background.withValues(alpha: 0.8),
          ),
        ),
      ),
    );
  }
}
