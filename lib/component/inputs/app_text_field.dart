import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:hotel_manager/theme/app_design.dart';

/// Premium reusable text field component
///
/// Supports TWO modes:
/// 1. FormBuilder mode (with `name` parameter) - for form-based screens
/// 2. Regular TextField mode (without `name`) - for simple inputs
///
/// Usage:
/// ```dart
/// // FormBuilder mode (for forms)
/// AppTextField(
///   name: 'field_name',
///   label: 'Label',
///   hint: 'Hint text',
/// )
///
/// // Regular mode (simple usage)
/// AppTextField(
///   labelText: 'Search',
///   controller: _controller,
///   onChanged: (value) => print(value),
/// )
/// ```
class AppTextField extends StatefulWidget {
  // FormBuilder mode parameters (backward compatible with CustomTextField)
  final String? name; // If provided, uses FormBuilder mode
  final String? label; // FormBuilder label
  final String? hint; // FormBuilder hint

  // Regular TextField parameters
  final String? labelText; // Regular mode label
  final String? hintText; // Regular mode hint
  final TextEditingController? controller;
  final void Function(String?)? onChanged;
  final String? Function(String?)? validator;

  // Common parameters
  final bool obscureText;
  final TextInputType? keyboardType;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final int maxLines;
  final int? maxLength;
  final String? initialValue;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final bool readOnly;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final void Function()? onTap;

  const AppTextField({
    super.key,
    // FormBuilder mode
    this.name,
    this.label,
    this.hint,
    // Regular mode
    this.labelText,
    this.hintText,
    this.controller,
    this.onChanged,
    // Common
    this.validator,
    this.obscureText = false,
    this.keyboardType,
    this.prefixIcon,
    this.suffixIcon,
    this.maxLines = 1,
    this.maxLength,
    this.initialValue,
    this.inputFormatters,
    this.enabled = true,
    this.readOnly = false,
    this.focusNode,
    this.textInputAction,
    this.onTap,
  });

  // Check if using FormBuilder mode
  bool get isFormBuilderMode => name != null;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  FocusNode? _internalFocusNode;

  FocusNode get _effectiveFocusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  bool get _isNumericKeyboard {
    final kt = widget.keyboardType;
    return kt != null && kt.index == TextInputType.number.index;
  }

  @override
  void initState() {
    super.initState();
    _effectiveFocusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      final oldNode = oldWidget.focusNode ?? _internalFocusNode;
      oldNode?.removeListener(_handleFocusChange);
      if (widget.focusNode != null && _internalFocusNode != null) {
        _internalFocusNode!.dispose();
        _internalFocusNode = null;
      }
      _effectiveFocusNode.addListener(_handleFocusChange);
    }
  }

  @override
  void dispose() {
    _effectiveFocusNode.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!_effectiveFocusNode.hasFocus || !_isNumericKeyboard) return;
    final ctrl = widget.controller;
    if (ctrl == null) return;
    final trimmed = ctrl.text.trim();
    if (trimmed == '0' || trimmed == '0.0' || trimmed == '0.00') {
      ctrl.clear();
      widget.onChanged?.call('');
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveLabel = widget.label ?? widget.labelText;
    final effectiveHint = widget.hint ?? widget.hintText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (effectiveLabel != null) ...[
          Text(
            effectiveLabel,
            style: AppDesign.labelLarge.copyWith(
              fontWeight: FontWeight.w500,
              color: AppDesign.neutral700,
            ),
          ),
          const SizedBox(height: AppDesign.space2),
        ],
        if (widget.isFormBuilderMode)
          _buildFormBuilderField(effectiveHint)
        else
          _buildRegularField(effectiveHint),
      ],
    );
  }

  Widget _buildFormBuilderField(String? hintText) {
    return FormBuilderTextField(
      name: widget.name!,
      controller: widget.controller,
      obscureText: widget.obscureText,
      keyboardType: widget.keyboardType,
      validator: widget.validator,
      maxLines: widget.maxLines,
      maxLength: widget.maxLength,
      initialValue: widget.initialValue,
      inputFormatters: widget.inputFormatters,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      focusNode: _effectiveFocusNode,
      textInputAction: widget.textInputAction,
      onTap: widget.onTap,
      style: AppDesign.bodyMedium,
      decoration: _buildInputDecoration(hintText),
      onChanged: widget.onChanged,
    );
  }

  Widget _buildRegularField(String? hintText) {
    return TextFormField(
      controller: widget.controller,
      initialValue: widget.initialValue,
      onChanged: widget.onChanged,
      validator: widget.validator,
      obscureText: widget.obscureText,
      keyboardType: widget.keyboardType,
      maxLines: widget.maxLines,
      maxLength: widget.maxLength,
      inputFormatters: widget.inputFormatters,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      focusNode: _effectiveFocusNode,
      textInputAction: widget.textInputAction,
      onTap: widget.onTap,
      style: AppDesign.bodyMedium,
      decoration: _buildInputDecoration(hintText),
    );
  }

  InputDecoration _buildInputDecoration(String? hintText) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: AppDesign.bodyMedium.copyWith(color: AppDesign.neutral400),
      prefixIcon: widget.prefixIcon != null
          ? Icon(widget.prefixIcon, color: AppDesign.neutral500, size: 20)
          : null,
      suffixIcon: widget.suffixIcon,
      counterText: widget.maxLength != null ? '' : null,
      filled: true,
      fillColor: widget.enabled ? AppDesign.neutral50 : AppDesign.neutral100,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppDesign.space3,
        vertical: AppDesign.space3,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDesign.radiusMd),
        borderSide: BorderSide(color: AppDesign.neutral300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDesign.radiusMd),
        borderSide: BorderSide(color: AppDesign.neutral300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDesign.radiusMd),
        borderSide: BorderSide(color: AppDesign.primaryStart, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDesign.radiusMd),
        borderSide: BorderSide(color: AppDesign.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDesign.radiusMd),
        borderSide: BorderSide(color: AppDesign.error, width: 2),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDesign.radiusMd),
        borderSide: BorderSide(color: AppDesign.neutral200),
      ),
    );
  }
}
