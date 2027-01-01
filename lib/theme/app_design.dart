import 'package:flutter/material.dart';
import 'package:hotel_manager/theme/sargon_theme_config.dart';

/// Design system constants for consistent, premium UI.
///
/// Static `const` tokens stay aligned with [SargonPalette.terracottaLinen]
/// so existing `const` widget call sites compile cleanly, while dynamic
/// getters ([primary], [primaryLight], [primaryDark], [secondary], [accent],
/// [surface], [background], [dynamicPrimaryGradient]) read live from
/// [SargonThemeConfig.palette].
class AppDesign {
  AppDesign._();

  // ==================== COLORS ====================

  /// Live semantic colors driven by [SargonThemeConfig.palette].
  static Color get primary => SargonThemeConfig.palette.primary;
  static Color get primaryLight =>
      Color.lerp(SargonThemeConfig.palette.primary, Colors.white, 0.22)!;
  static Color get primaryDark =>
      Color.lerp(SargonThemeConfig.palette.primary, Colors.black, 0.2)!;
  static Color get secondary => SargonThemeConfig.palette.secondary;
  static Color get accent => SargonThemeConfig.palette.accent;
  static Color get surface => SargonThemeConfig.palette.surfaceLight;
  static Color get background => SargonThemeConfig.palette.backgroundLight;

  static LinearGradient get dynamicPrimaryGradient => LinearGradient(
        colors: [primary, primaryLight],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  /// Primary gradient colors (const aliases aligned with terracottaLinen).
  static const Color primaryStart = Color(0xFF9A3412); // Deep terracotta
  static const Color primaryEnd = Color(0xFFB45309); // Warm bronze amber

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryStart, primaryEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Status colors (aligned with terracottaLinen).
  static const Color success = Color(0xFF15803D); // Forest green
  static const Color warning = Color(0xFFB45309); // Warm amber
  static const Color error = Color(0xFFB91C1C); // Deep crimson
  static const Color info = Color(0xFF0F766E); // Deep teal

  /// Warm stone/linen neutral scale.
  static const Color neutral50 = Color(0xFFFAF8F5);
  static const Color neutral100 = Color(0xFFF5F1EB);
  static const Color neutral200 = Color(0xFFE7E2DA);
  static const Color neutral300 = Color(0xFFD6CFC4);
  static const Color neutral400 = Color(0xFFA8A29E);
  static const Color neutral500 = Color(0xFF78716C);
  static const Color neutral600 = Color(0xFF57534E);
  static const Color neutral700 = Color(0xFF44403C);
  static const Color neutral800 = Color(0xFF292524);
  static const Color neutral900 = Color(0xFF1C1917);

  // ==================== SPACING ====================

  /// 8px grid system
  static const double space1 = 4.0;
  static const double space2 = 8.0;
  static const double space3 = 12.0;
  static const double space4 = 16.0;
  static const double space5 = 20.0;
  static const double space6 = 24.0;
  static const double space8 = 32.0;
  static const double space10 = 40.0;
  static const double space12 = 48.0;
  static const double space16 = 64.0;

  // ==================== BORDER RADIUS ====================

  static const double radiusXs = 4.0;
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 20.0;
  static const double radius2xl = 24.0;
  static const double radiusFull = 9999.0;

  // ==================== SHADOWS ====================

  static List<BoxShadow> shadowSm = [
    BoxShadow(
      color: neutral900.withValues(alpha: 0.05),
      blurRadius: 2,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> shadowMd = [
    BoxShadow(
      color: neutral900.withValues(alpha: 0.1),
      blurRadius: 8,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> shadowLg = [
    BoxShadow(
      color: neutral900.withValues(alpha: 0.15),
      blurRadius: 16,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> shadowXl = [
    BoxShadow(
      color: neutral900.withValues(alpha: 0.2),
      blurRadius: 24,
      offset: const Offset(0, 12),
    ),
  ];

  /// Glow effect for interactive elements (reduced for subtlety)
  static List<BoxShadow> glowEffect(Color color) => [
    BoxShadow(
      color: color.withValues(alpha: 0.15), // Reduced from 0.3
      blurRadius: 8, // Reduced from 12
      spreadRadius: 1, // Reduced from 2
    ),
  ];

  // ==================== ANIMATIONS ====================

  static const Duration durationFast = Duration(milliseconds: 150);
  static const Duration durationNormal = Duration(milliseconds: 250);
  static const Duration durationSlow = Duration(milliseconds: 350);

  static const Curve curveDefault = Curves.easeInOut;
  static const Curve curveEmphasized = Curves.easeOutCubic;

  // ==================== GLASSMORPHISM ====================

  /// Creates a glassmorphism effect
  static BoxDecoration glassmorphism({
    Color? color,
    double blur = 10,
    List<BoxShadow>? shadows,
  }) {
    return BoxDecoration(
      color: (color ?? Colors.white).withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(radiusLg),
      border: Border.all(
        color: Colors.white.withValues(alpha: 0.2),
        width: 1.5,
      ),
      boxShadow: shadows ?? shadowMd,
    );
  }

  // ==================== INPUTS ====================

  /// Standard input decoration for the app
  static InputDecoration inputDecoration({
    required String label,
    String? hint,
    IconData? prefixIcon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon != null ? Icon(prefixIcon) : null,
      suffixIcon: suffix,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(radiusMd)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMd),
        borderSide: const BorderSide(color: neutral300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMd),
        borderSide: BorderSide(color: primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMd),
        borderSide: BorderSide(color: SargonThemeConfig.palette.error),
      ),
      filled: true,
      fillColor: surface,
    );
  }

  // ==================== TYPOGRAPHY ====================

  /// Text styles following Material Design 3
  static const TextStyle displayLarge = TextStyle(
    fontSize: 57,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.25,
  );

  static const TextStyle displayMedium = TextStyle(
    fontSize: 45,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle displaySmall = TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle headlineLarge = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle headlineMedium = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle headlineSmall = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle titleLarge = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle titleMedium = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.15,
  );

  static const TextStyle titleSmall = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.5,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.25,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.4,
  );

  static const TextStyle labelLarge = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
  );

  static const TextStyle labelMedium = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
  );

  static const TextStyle labelSmall = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
  );
}
