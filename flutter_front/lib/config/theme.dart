import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'colors.dart';

class KineticNoirTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: KineticNoirColors.background,
      colorScheme: const ColorScheme.dark(
        primary: KineticNoirColors.primary,
        onPrimary: KineticNoirColors.onPrimary,
        primaryContainer: KineticNoirColors.primaryContainer,
        onPrimaryContainer: KineticNoirColors.onPrimaryContainer,
        secondary: KineticNoirColors.secondary,
        onSecondary: KineticNoirColors.onSecondary,
        secondaryContainer: KineticNoirColors.secondaryContainer,
        onSecondaryContainer: KineticNoirColors.onSecondaryContainer,
        tertiary: KineticNoirColors.tertiary,
        onTertiary: KineticNoirColors.onTertiary,
        tertiaryContainer: KineticNoirColors.tertiaryContainer,
        onTertiaryContainer: KineticNoirColors.onTertiaryContainer,
        error: KineticNoirColors.error,
        onError: KineticNoirColors.onError,
        errorContainer: KineticNoirColors.errorContainer,
        onErrorContainer: KineticNoirColors.onErrorContainer,
        background: KineticNoirColors.background,
        onBackground: KineticNoirColors.onBackground,
        surface: KineticNoirColors.surface,
        onSurface: KineticNoirColors.onSurface,
        surfaceVariant: KineticNoirColors.surfaceVariant,
        onSurfaceVariant: KineticNoirColors.onSurfaceVariant,
        outline: KineticNoirColors.outline,
        outlineVariant: KineticNoirColors.outlineVariant,
        inverseSurface: KineticNoirColors.inverseSurface,
        onInverseSurface: KineticNoirColors.inverseOnSurface,
        inversePrimary: KineticNoirColors.inversePrimary,
        surfaceTint: KineticNoirColors.surfaceTint,
      ),
      textTheme: _buildTextTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: KineticNoirColors.surface.withOpacity(0.8),
        elevation: 0,
        centerTitle: false,
        titleTextStyle: _buildTextTheme().headlineMedium,
      ),
      cardTheme: const CardThemeData(
        color: KineticNoirColors.surfaceContainer,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: KineticNoirColors.glassBorder),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: KineticNoirColors.primaryContainer,
          foregroundColor: KineticNoirColors.onPrimaryContainer,
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          textStyle: GoogleFonts.archivoNarrow(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.7,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: KineticNoirColors.primaryContainer,
          side: const BorderSide(color: KineticNoirColors.primaryContainer, width: 2),
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: KineticNoirColors.surfaceContainerLowest,
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: KineticNoirColors.outline),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: KineticNoirColors.outline),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: KineticNoirColors.secondaryFixed, width: 2),
        ),
      ),
    );
  }

  static TextTheme _buildTextTheme() {
    return TextTheme(
      // Headline XL
      displayLarge: GoogleFonts.archivoNarrow(
        fontSize: 48,
        fontWeight: FontWeight.w700,
        height: 1.1,
        letterSpacing: -0.96,
        color: KineticNoirColors.onSurface,
      ),
      // Headline LG
      headlineLarge: GoogleFonts.archivoNarrow(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: KineticNoirColors.onSurface,
      ),
      // Headline LG Mobile
      headlineMedium: GoogleFonts.archivoNarrow(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.2,
        color: KineticNoirColors.onSurface,
      ),
      // Headline MD
      headlineSmall: GoogleFonts.archivoNarrow(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: KineticNoirColors.onSurface,
      ),
      // Body LG
      bodyLarge: GoogleFonts.archivoNarrow(
        fontSize: 18,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: KineticNoirColors.onSurface,
      ),
      // Body MD
      bodyMedium: GoogleFonts.archivoNarrow(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: KineticNoirColors.onSurface,
      ),
      // Label MD
      labelLarge: GoogleFonts.archivoNarrow(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 0.7,
        color: KineticNoirColors.onSurface,
      ),
      // Label SM
      labelSmall: GoogleFonts.archivoNarrow(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        height: 1.1,
        letterSpacing: 1.2,
        color: KineticNoirColors.onSurface,
      ),
    );
  }

  // Spacing Constants
  static const double spacingBase = 4.0;
  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 16.0;
  static const double spacingLg = 24.0;
  static const double spacingXl = 40.0;
  static const double spacingGutter = 16.0;
  static const double marginMobile = 16.0;
  static const double marginDesktop = 32.0;
  static const double stackSm = 8.0;
  static const double stackMd = 16.0;
  static const double stackLg = 32.0;
}
