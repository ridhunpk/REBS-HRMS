import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  /// Modern SaaS indigo-blue for primary actions & navigation highlights.
  static const Color primaryAction = Color(0xFF2563EB);
  static const Color primarySoft = Color(0xFFEFF6FF);
  static const Color surfaceTint = Color(0xFFF8FAFC);
  static const Color cardBorder = Color(0xFFE2E8F0);
  static const Color inkPrimary = Color(0xFF0F172A);
  static const Color inkMuted = Color(0xFF64748B);

  static ThemeData light() {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: primaryAction,
      brightness: Brightness.light,
      surface: Colors.white,
    );

    final scheme = baseScheme.copyWith(
      primary: primaryAction,
      onPrimary: Colors.white,
      primaryContainer: primarySoft,
      onPrimaryContainer: const Color(0xFF1E40AF),
      secondary: const Color(0xFF1E293B),
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFF1F5F9),
      onSecondaryContainer: inkPrimary,
      surface: Colors.white,
      onSurface: inkPrimary,
      onSurfaceVariant: inkMuted,
      outlineVariant: cardBorder,
      surfaceContainerHighest: const Color(0xFFF1F5F9),
    );

    final fontFamily = GoogleFonts.plusJakartaSans().fontFamily;
    final defaultTheme = ThemeData(
      brightness: Brightness.light,
      useMaterial3: true,
    ).textTheme;

    final compactTextTheme = defaultTheme
        .copyWith(
          headlineSmall: defaultTheme.headlineSmall?.copyWith(fontSize: 20),
          titleLarge: defaultTheme.titleLarge?.copyWith(fontSize: 18),
          titleMedium: defaultTheme.titleMedium?.copyWith(fontSize: 15),
          titleSmall: defaultTheme.titleSmall?.copyWith(fontSize: 13.5),
          bodyLarge: defaultTheme.bodyLarge?.copyWith(fontSize: 14),
          bodyMedium: defaultTheme.bodyMedium?.copyWith(fontSize: 13),
          bodySmall: defaultTheme.bodySmall?.copyWith(fontSize: 11.5),
          labelLarge: defaultTheme.labelLarge?.copyWith(fontSize: 13),
          labelMedium: defaultTheme.labelMedium?.copyWith(fontSize: 11.5),
          labelSmall: defaultTheme.labelSmall?.copyWith(fontSize: 10.5),
        )
        .apply(
          fontFamily: fontFamily,
          bodyColor: inkPrimary,
          displayColor: inkPrimary,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: surfaceTint,
      fontFamily: fontFamily,
      textTheme: compactTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: compactTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: inkPrimary,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: cardBorder),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: Colors.white,
        indicatorColor: primarySoft,
        selectedIconTheme: const IconThemeData(color: primaryAction),
        unselectedIconTheme: const IconThemeData(color: inkMuted),
        selectedLabelTextStyle: compactTextTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: primaryAction,
        ),
        unselectedLabelTextStyle: compactTextTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w500,
          color: inkMuted,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        labelStyle: compactTextTheme.bodyMedium?.copyWith(color: inkMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryAction, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 11,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryAction,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 44),
          textStyle: compactTextTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: inkPrimary,
          side: const BorderSide(color: cardBorder),
          minimumSize: const Size(0, 44),
          textStyle: compactTextTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryAction,
          textStyle: compactTextTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: cardBorder,
        thickness: 1,
      ),
    );
  }
}
