import 'package:flutter/material.dart';
import 'package:hotel_manager/theme/app_design.dart';
import 'package:hotel_manager/theme/sargon_theme_config.dart';

/// Premium button component with loading states, variants, and press motion.
class PremiumButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final ButtonVariant variant;
  final bool isFullWidth;

  const PremiumButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.variant = ButtonVariant.primary,
    this.isFullWidth = false,
  });

  const PremiumButton.primary({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.isFullWidth = false,
  }) : variant = ButtonVariant.primary;

  const PremiumButton.secondary({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.isFullWidth = false,
  }) : variant = ButtonVariant.secondary;

  const PremiumButton.outline({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.isFullWidth = false,
  }) : variant = ButtonVariant.outline;

  const PremiumButton.danger({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.isFullWidth = false,
  }) : variant = ButtonVariant.danger;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool isDisabled = onPressed == null || isLoading;
    final Color textColor = _resolveTextColor(colorScheme, isDisabled);
    final RoundedRectangleBorder shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SargonThemeConfig.buttonRadius),
    );
    const EdgeInsetsGeometry padding = EdgeInsets.symmetric(
      horizontal: AppDesign.space6,
      vertical: AppDesign.space4,
    );

    final Widget buttonChild = Row(
      mainAxisSize: isFullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (isLoading)
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(textColor),
            ),
          )
        else if (icon != null)
          Icon(icon, size: 20, color: textColor),
        if (isLoading || icon != null) const SizedBox(width: AppDesign.space2),
        Text(
          isLoading ? 'Loading...' : label,
          style: AppDesign.labelLarge.copyWith(color: textColor),
        ),
      ],
    );

    final Widget button = switch (variant) {
      ButtonVariant.primary => FilledButton(
          onPressed: isDisabled ? null : onPressed,
          style: _filledStyle(
            colorScheme: colorScheme,
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            focusColor: colorScheme.primary.withValues(alpha: 0.45),
            padding: padding,
            shape: shape,
          ),
          child: buttonChild,
        ),
      ButtonVariant.secondary => FilledButton(
          onPressed: isDisabled ? null : onPressed,
          style: _filledStyle(
            colorScheme: colorScheme,
            backgroundColor: colorScheme.surfaceContainerHighest,
            foregroundColor: colorScheme.onSurface,
            focusColor: colorScheme.primary.withValues(alpha: 0.45),
            padding: padding,
            shape: shape,
          ),
          child: buttonChild,
        ),
      ButtonVariant.outline => OutlinedButton(
          onPressed: isDisabled ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: colorScheme.primary,
            disabledForegroundColor:
                colorScheme.onSurface.withValues(alpha: 0.38),
            padding: padding,
            shape: shape,
          ).copyWith(
            side: WidgetStateProperty.resolveWith<BorderSide>(
              (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                    width: 1.2,
                  );
                }
                if (states.contains(WidgetState.focused)) {
                  return BorderSide(color: colorScheme.primary, width: 2.0);
                }
                return BorderSide(color: colorScheme.primary, width: 1.5);
              },
            ),
            overlayColor: WidgetStateProperty.resolveWith<Color?>(
              (Set<WidgetState> states) {
                if (states.contains(WidgetState.focused)) {
                  return colorScheme.primary.withValues(alpha: 0.12);
                }
                if (states.contains(WidgetState.hovered)) {
                  return colorScheme.primary.withValues(alpha: 0.06);
                }
                return null;
              },
            ),
          ),
          child: buttonChild,
        ),
      ButtonVariant.danger => FilledButton(
          onPressed: isDisabled ? null : onPressed,
          style: _filledStyle(
            colorScheme: colorScheme,
            backgroundColor: colorScheme.error,
            foregroundColor: colorScheme.onError,
            focusColor: colorScheme.error.withValues(alpha: 0.5),
            padding: padding,
            shape: shape,
          ),
          child: buttonChild,
        ),
    };

    final Widget sizedButton = SizedBox(
      width: isFullWidth ? double.infinity : null,
      child: button,
    );

    if (isDisabled || !SargonThemeConfig.enableAnimations) {
      return sizedButton;
    }

    return SargonTapScale(
      pressedScale: 0.97,
      child: sizedButton,
    );
  }

  ButtonStyle _filledStyle({
    required ColorScheme colorScheme,
    required Color backgroundColor,
    required Color foregroundColor,
    required Color focusColor,
    required EdgeInsetsGeometry padding,
    required RoundedRectangleBorder shape,
  }) {
    return FilledButton.styleFrom(
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      disabledBackgroundColor: colorScheme.onSurface.withValues(alpha: 0.12),
      disabledForegroundColor: colorScheme.onSurface.withValues(alpha: 0.38),
      padding: padding,
      shape: shape,
    ).copyWith(
      side: WidgetStateProperty.resolveWith<BorderSide?>(
        (Set<WidgetState> states) {
          if (states.contains(WidgetState.focused)) {
            return BorderSide(color: focusColor, width: 2.0);
          }
          return null;
        },
      ),
    );
  }

  Color _resolveTextColor(ColorScheme colorScheme, bool isDisabled) {
    if (isDisabled) {
      return colorScheme.onSurface.withValues(alpha: 0.38);
    }

    return switch (variant) {
      ButtonVariant.primary => colorScheme.onPrimary,
      ButtonVariant.secondary => colorScheme.onSurface,
      ButtonVariant.outline => colorScheme.primary,
      ButtonVariant.danger => colorScheme.onError,
    };
  }
}

enum ButtonVariant { primary, secondary, outline, danger }
