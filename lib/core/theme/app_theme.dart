import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../constants/palette.dart';

abstract final class HavLayout {
  static const gap = 8.0;
  static const inset = 16.0;
  static const section = 24.0;
  static const heroRadius = 26.0;
  static const page = EdgeInsets.fromLTRB(inset, gap, inset, 32);
  static const transition = Duration(milliseconds: 240);
  static const number = Duration(milliseconds: 350);
}

class AppTheme {
  static ThemeData charcoal() {
    final day = light();
    final scheme = ColorScheme.fromSeed(
      seedColor: HavColors.sage,
      brightness: Brightness.dark,
      primary: HavColors.sage,
      onPrimary: HavColors.ink,
      secondaryContainer: HavColors.positiveInk,
      onSecondaryContainer: HavColors.background,
      surface: const Color(0xFF28323F),
      onSurface: HavColors.background,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: HavColors.ink,
      fontFamily: 'Inter',
      textTheme: day.textTheme.apply(
        bodyColor: HavColors.background,
        displayColor: HavColors.background,
      ),
      appBarTheme: day.appBarTheme.copyWith(
        backgroundColor: HavColors.ink,
        foregroundColor: HavColors.background,
        titleTextStyle: day.appBarTheme.titleTextStyle?.copyWith(
          color: HavColors.background,
        ),
      ),
      inputDecorationTheme: day.inputDecorationTheme.copyWith(
        fillColor: scheme.surface,
        labelStyle: const TextStyle(color: HavColors.background),
        focusedBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: HavColors.sage),
        ),
      ),
      bottomSheetTheme: day.bottomSheetTheme,
    );
  }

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
        headlineLarge: jakarta(38, FontWeight.w800, -0.6),
        headlineMedium: jakarta(26, FontWeight.w700, -0.4),
        headlineSmall: jakarta(22, FontWeight.w600, -0.2),
        titleLarge: jakarta(18, FontWeight.w700),
        titleMedium: jakarta(16, FontWeight.w600),
        titleSmall: jakarta(14, FontWeight.w600),
        bodyLarge: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 15,
          color: HavColors.ink,
        ),
        bodyMedium: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          color: HavColors.ink,
        ),
        bodySmall: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          color: HavColors.inkSecondary,
        ),
        labelLarge: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: HavColors.ink,
        ),
        labelSmall: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: HavColors.inkSecondary,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
          fontSize: 24,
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
          minimumSize: const Size(48, 48),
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
          minimumSize: const Size(48, 48),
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
            fontSize: 12,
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
