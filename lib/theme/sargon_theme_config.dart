import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Curated hospitality color presets for Sargon.
enum SargonThemePreset {
  warmEmerald,
  saffronObsidian,
  royalIndigo,
  terracottaLinen,
}

/// Page transition styles applied by [SargonThemeConfig.buildTransitionPage].
enum SargonPageTransitionStyle {
  fadeSlide,
  fade,
  scale,
  none,
}

/// Immutable semantic palette for light and dark surfaces.
class SargonPalette {
  const SargonPalette({
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.surfaceLight,
    required this.backgroundLight,
    required this.surfaceDark,
    required this.backgroundDark,
    required this.success,
    required this.warning,
    required this.error,
  });

  final Color primary;
  final Color secondary;
  final Color accent;
  final Color surfaceLight;
  final Color backgroundLight;
  final Color surfaceDark;
  final Color backgroundDark;
  final Color success;
  final Color warning;
  final Color error;

  static const SargonPalette warmEmerald = SargonPalette(
    primary: Color(0xFF0F766E),
    secondary: Color(0xFF115E59),
    accent: Color(0xFFD97706),
    surfaceLight: Color(0xFFFFFFFF),
    backgroundLight: Color(0xFFF8FAFC),
    surfaceDark: Color(0xFF1E293B),
    backgroundDark: Color(0xFF0F172A),
    success: Color(0xFF059669),
    warning: Color(0xFFD97706),
    error: Color(0xFFDC2626),
  );

  static const SargonPalette saffronObsidian = SargonPalette(
    primary: Color(0xFFC2410C),
    secondary: Color(0xFF9A3412),
    accent: Color(0xFFEAB308),
    surfaceLight: Color(0xFFFFFDF9),
    backgroundLight: Color(0xFFFAF7F2),
    surfaceDark: Color(0xFF1C1917),
    backgroundDark: Color(0xFF0C0A09),
    success: Color(0xFF15803D),
    warning: Color(0xFFCA8A04),
    error: Color(0xFFDC2626),
  );

  static const SargonPalette royalIndigo = SargonPalette(
    primary: Color(0xFF3730A3),
    secondary: Color(0xFF4F46E5),
    accent: Color(0xFFD97706),
    surfaceLight: Color(0xFFFFFFFF),
    backgroundLight: Color(0xFFF8FAFC),
    surfaceDark: Color(0xFF1E1B4B),
    backgroundDark: Color(0xFF0F172A),
    success: Color(0xFF059669),
    warning: Color(0xFFD97706),
    error: Color(0xFFE11D48),
  );

  static const SargonPalette terracottaLinen = SargonPalette(
    primary: Color(0xFF9A3412), // Deep terracotta (WCAG AAA on white)
    secondary: Color(0xFF1C1917), // Rich espresso slate (WCAG AAA on white)
    accent: Color(0xFF0F766E), // Deep emerald teal (WCAG AA on white)
    surfaceLight: Color(0xFFFFFEFC), // Warm porcelain
    backgroundLight: Color(0xFFFAF8F5), // Crisp linen
    surfaceDark: Color(0xFF292524), // Warm charcoal
    backgroundDark: Color(0xFF1C1917), // Deep espresso
    success: Color(0xFF15803D), // Forest green
    warning: Color(0xFFB45309), // Warm bronze amber
    error: Color(0xFFB91C1C), // Deep crimson
  );
}

/// Single source of truth for Sargon's active theme preset, radii, and motion.
class SargonThemeConfig {
  SargonThemeConfig._();

  static SargonThemePreset activePreset = SargonThemePreset.terracottaLinen;
  static SargonPageTransitionStyle pageTransitionStyle =
      SargonPageTransitionStyle.fadeSlide;
  static bool enableAnimations = true;

  // Radii
  static const double cardRadius = 16;
  static const double buttonRadius = 12;
  static const double inputRadius = 12;
  static const double chipRadius = 10;

  // Motion tokens
  static const Duration fastDuration = Duration(milliseconds: 140);
  static const Duration normalDuration = Duration(milliseconds: 240);
  static const Duration pageTransitionDuration = Duration(milliseconds: 260);
  static const Curve defaultCurve = Curves.easeOutCubic;

  /// Returns the palette matching [activePreset].
  static SargonPalette get palette => switch (activePreset) {
        SargonThemePreset.warmEmerald => SargonPalette.warmEmerald,
        SargonThemePreset.saffronObsidian => SargonPalette.saffronObsidian,
        SargonThemePreset.royalIndigo => SargonPalette.royalIndigo,
        SargonThemePreset.terracottaLinen => SargonPalette.terracottaLinen,
      };

  /// Builds a [GoRouter] page respecting [enableAnimations] and
  /// [pageTransitionStyle].
  static CustomTransitionPage<T> buildTransitionPage<T>({
    required LocalKey key,
    required Widget child,
  }) {
    final bool animate = enableAnimations &&
        pageTransitionStyle != SargonPageTransitionStyle.none;
    final Duration duration = animate ? pageTransitionDuration : Duration.zero;

    return CustomTransitionPage<T>(
      key: key,
      child: child,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        Widget pageChild,
      ) {
        if (!animate) return pageChild;
        final Animation<double> curved = CurvedAnimation(
          parent: animation,
          curve: defaultCurve,
        );
        return switch (pageTransitionStyle) {
          SargonPageTransitionStyle.fadeSlide => FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.03),
                  end: Offset.zero,
                ).animate(curved),
                child: pageChild,
              ),
            ),
          SargonPageTransitionStyle.fade => FadeTransition(
              opacity: curved,
              child: pageChild,
            ),
          SargonPageTransitionStyle.scale => FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.97, end: 1).animate(curved),
                child: pageChild,
              ),
            ),
          SargonPageTransitionStyle.none => pageChild,
        };
      },
    );
  }
}

/// Applies a subtle press scale without stealing gesture arena taps from child.
class SargonTapScale extends StatefulWidget {
  const SargonTapScale({
    super.key,
    required this.child,
    this.pressedScale = 0.97,
  });

  final Widget child;
  final double pressedScale;

  @override
  State<SargonTapScale> createState() => _SargonTapScaleState();
}

class _SargonTapScaleState extends State<SargonTapScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    if (!SargonThemeConfig.enableAnimations) return widget.child;

    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1,
        duration: SargonThemeConfig.fastDuration,
        curve: SargonThemeConfig.defaultCurve,
        child: widget.child,
      ),
    );
  }
}

/// Gently fades and slides [child] into place on first mount.
class SargonFadeSlideIn extends StatefulWidget {
  const SargonFadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offsetY = 12,
  });

  final Widget child;
  final Duration delay;
  final double offsetY;

  @override
  State<SargonFadeSlideIn> createState() => _SargonFadeSlideInState();
}

class _SargonFadeSlideInState extends State<SargonFadeSlideIn> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    if (!SargonThemeConfig.enableAnimations) {
      _visible = true;
      return;
    }
    if (widget.delay == Duration.zero) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _visible = true);
      });
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) setState(() => _visible = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!SargonThemeConfig.enableAnimations) return widget.child;

    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: SargonThemeConfig.normalDuration,
      curve: SargonThemeConfig.defaultCurve,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : Offset(0, widget.offsetY / 100),
        duration: SargonThemeConfig.normalDuration,
        curve: SargonThemeConfig.defaultCurve,
        child: widget.child,
      ),
    );
  }
}
