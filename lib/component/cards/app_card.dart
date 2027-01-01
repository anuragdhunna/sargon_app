import 'package:flutter/material.dart';
import 'package:hotel_manager/theme/sargon_theme_config.dart';

/// Surface card with theme-aware border and smooth hover/tap elevation.
class AppCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? color;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.color,
  });

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  void _setHovered(bool value) {
    if (_isHovered != value) setState(() => _isHovered = value);
  }

  void _setPressed(bool value) {
    if (_isPressed != value) setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isInteractive = widget.onTap != null;
    final bool animate = SargonThemeConfig.enableAnimations;
    final Duration duration =
        animate ? SargonThemeConfig.fastDuration : Duration.zero;
    final BorderRadius borderRadius =
        BorderRadius.circular(SargonThemeConfig.cardRadius);

    final Color borderColor = isInteractive && _isHovered
        ? colorScheme.primary.withValues(alpha: 0.35)
        : colorScheme.outlineVariant.withValues(alpha: 0.45);

    final double shadowAlpha = isInteractive && _isPressed
        ? (isDark ? 0.14 : 0.03)
        : isInteractive && _isHovered
            ? (isDark ? 0.32 : 0.10)
            : (isDark ? 0.22 : 0.05);

    final double blurRadius = isInteractive && _isPressed
        ? 4
        : isInteractive && _isHovered
            ? 16
            : 8;

    final Offset shadowOffset = isInteractive && _isPressed
        ? const Offset(0, 1)
        : isInteractive && _isHovered
            ? const Offset(0, 6)
            : const Offset(0, 2);

    final Widget cardBody = AnimatedContainer(
      duration: duration,
      curve: SargonThemeConfig.defaultCurve,
      decoration: BoxDecoration(
        color: widget.color ?? colorScheme.surface,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: shadowAlpha),
            blurRadius: blurRadius,
            offset: shadowOffset,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onHover: isInteractive ? _setHovered : null,
          onHighlightChanged: isInteractive ? _setPressed : null,
          borderRadius: borderRadius,
          child: Padding(
            padding: widget.padding ?? const EdgeInsets.all(16.0),
            child: widget.child,
          ),
        ),
      ),
    );

    if (!isInteractive || !animate) return cardBody;

    return AnimatedScale(
      scale: _isPressed ? 0.985 : 1.0,
      duration: duration,
      curve: SargonThemeConfig.defaultCurve,
      child: cardBody,
    );
  }
}
