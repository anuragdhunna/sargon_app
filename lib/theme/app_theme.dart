import 'package:flutter/material.dart';
import 'package:hotel_manager/theme/sargon_theme_config.dart';

/// App-wide color definitions for easy theme customization.
/// Static constants stay aligned with the default [SargonPalette.terracottaLinen].
class AppColors {
  // Primary Colors
  static const Color primary = Color(0xFF9A3412); // Deep Terracotta
  static const Color primaryDark = Color(0xFF7C2D12);
  static const Color primaryLight = Color(0xFF14B8A6);

  // Secondary Colors
  static const Color secondary = Color(0xFF1C1917); // Rich Espresso Slate
  static const Color secondaryDark = Color(0xFF134E4A);
  static const Color secondaryLight = Color(0xFF2DD4BF);

  // Accent Colors
  static const Color accent = Color(0xFF0F766E); // Deep Emerald Teal
  static const Color accentDark = Color(0xFFB45309);
  static const Color accentLight = Color(0xFFF59E0B);

  // Status Colors
  static const Color success = Color(0xFF059669); // Emerald
  static const Color warning = Color(0xFFD97706); // Amber
  static const Color error = Color(0xFFDC2626); // Red
  static const Color info = Color(0xFF0284C7); // Sky

  // Room Status Colors
  static const Color roomAvailable = Color(0xFF10B981); // Green
  static const Color roomOccupied = Color(0xFFEF4444); // Red
  static const Color roomCleaning = Color(0xFF3B82F6); // Blue
  static const Color roomMaintenance = Color(0xFFF59E0B); // Orange
  static const Color roomReserved = Color(0xFF8B5CF6); // Purple

  // Neutral Colors
  static const Color textPrimary = Color(0xFF0F172A); // Slate 900
  static const Color textSecondary = Color(0xFF64748B); // Slate 500
  static const Color textTertiary = Color(0xFF94A3B8); // Slate 400

  static const Color background = Color(0xFFFFFFFF); // White
  static const Color backgroundAlt = Color(0xFFF8FAFC); // Slate 50
  static const Color surface = Color(0xFFFFFFFF); // White
  static const Color surfaceAlt = Color(0xFFF1F5F9); // Slate 100

  static const Color border = Color(0xFFE2E8F0); // Slate 200
  static const Color borderDark = Color(0xFFCBD5E1); // Slate 300

  // Overlay
  static const Color overlay = Color(0x80000000); // Black 50%
}

/// App theme configuration driven by [SargonThemeConfig].
class AppTheme {
  static ThemeData get lightTheme => _buildTheme(Brightness.light);

  static ThemeData get darkTheme => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    final SargonPalette p = SargonThemeConfig.palette;
    final Color surface = isDark ? p.surfaceDark : p.surfaceLight;
    final Color background = isDark ? p.backgroundDark : p.backgroundLight;
    final Color borderColor =
        isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.border;

    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: p.primary,
      brightness: brightness,
      primary: p.primary,
      secondary: p.secondary,
      tertiary: p.accent,
      error: p.error,
      surface: surface,
    );

    final BorderRadius cardBorder =
        BorderRadius.circular(SargonThemeConfig.cardRadius);
    final BorderRadius buttonBorder =
        BorderRadius.circular(SargonThemeConfig.buttonRadius);
    final BorderRadius inputBorder =
        BorderRadius.circular(SargonThemeConfig.inputRadius);
    final BorderRadius chipBorder =
        BorderRadius.circular(SargonThemeConfig.chipRadius);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? p.surfaceDark : p.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: cardBorder,
          side: BorderSide(color: borderColor),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: chipBorder),
        side: BorderSide(color: borderColor),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: inputBorder,
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputBorder,
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputBorder,
          borderSide: BorderSide(color: p.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: inputBorder,
          borderSide: BorderSide(color: p.error),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: buttonBorder),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? Colors.white : p.primary,
          side: BorderSide(color: borderColor),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: buttonBorder),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isDark ? p.accent : p.primary,
        ),
      ),
    );
  }
}
