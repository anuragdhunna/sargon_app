import 'package:flutter/material.dart';

import '../../theme/app_design.dart';
import '../inputs/app_text_field.dart';

/// Reusable dialog with 1-tap suggestion chips and an `'Other / Custom'` input.
///
/// Returns the trimmed non-empty reason string when confirmed, or `null` if
/// cancelled.
class ReasonPickerDialog extends StatefulWidget {
  /// Label for the manual input chip option.
  static const String otherOption = 'Other / Custom';

  /// Dialog heading.
  final String title;

  /// Optional supporting copy shown under the title.
  final String? subtitle;

  /// Optional warning banner displayed above the extra slot and chips.
  final String? warningNote;

  /// One-tap preset reasons presented as [ChoiceChip] items.
  final List<String> suggestions;

  /// Optional extra widget slot (e.g. a refund amount input).
  final Widget? extra;

  /// Confirm button text.
  final String confirmText;

  /// Cancel button text.
  final String cancelText;

  /// Highlights the confirm button as destructive when `true`.
  final bool isDangerous;

  /// Label for the custom reason text field.
  final String reasonLabel;

  /// Hint for the custom reason text field.
  final String reasonHint;

  /// Optional pre-selected reason.
  final String? initialReason;

  /// Creates a [ReasonPickerDialog].
  const ReasonPickerDialog({
    super.key,
    required this.title,
    required this.suggestions,
    this.subtitle,
    this.warningNote,
    this.extra,
    this.confirmText = 'Confirm',
    this.cancelText = 'Cancel',
    this.isDangerous = false,
    this.reasonLabel = 'Custom Reason',
    this.reasonHint = 'Enter reason...',
    this.initialReason,
  });

  /// Shows a [ReasonPickerDialog] and returns the chosen reason or `null`.
  static Future<String?> show(
    BuildContext context, {
    required String title,
    required List<String> suggestions,
    String? subtitle,
    String? warningNote,
    Widget? extra,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    bool isDangerous = false,
    String reasonLabel = 'Custom Reason',
    String reasonHint = 'Enter reason...',
    String? initialReason,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => ReasonPickerDialog(
        title: title,
        suggestions: suggestions,
        subtitle: subtitle,
        warningNote: warningNote,
        extra: extra,
        confirmText: confirmText,
        cancelText: cancelText,
        isDangerous: isDangerous,
        reasonLabel: reasonLabel,
        reasonHint: reasonHint,
        initialReason: initialReason,
      ),
    );
  }

  @override
  State<ReasonPickerDialog> createState() => _ReasonPickerDialogState();
}

class _ReasonPickerDialogState extends State<ReasonPickerDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _customCtrl = TextEditingController();
  late final List<String> _options;
  String? _selected;
  String? _selectionError;

  @override
  void initState() {
    super.initState();
    _options = <String>[
      ...widget.suggestions.where((String s) => s != ReasonPickerDialog.otherOption),
      ReasonPickerDialog.otherOption,
    ];
    final String? initial = widget.initialReason?.trim();
    if (initial != null && initial.isNotEmpty) {
      if (_options.contains(initial)) {
        _selected = initial;
      } else {
        _selected = ReasonPickerDialog.otherOption;
        _customCtrl.text = initial;
      }
    }
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  void _confirm() {
    final bool formValid = _formKey.currentState?.validate() ?? true;
    final String? picked = _selected;
    if (picked == null) {
      setState(() => _selectionError = 'Please select or enter a reason');
      return;
    }
    if (!formValid) return;

    final String reason = (picked == ReasonPickerDialog.otherOption
            ? _customCtrl.text
            : picked)
        .trim();
    if (reason.isEmpty) {
      setState(() => _selectionError = 'Please enter a reason');
      return;
    }
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool isCustom = _selected == ReasonPickerDialog.otherOption;

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (widget.subtitle != null) ...<Widget>[
                  Text(widget.subtitle!, style: AppDesign.bodyMedium),
                  const SizedBox(height: AppDesign.space3),
                ],
                if (widget.warningNote != null) ...<Widget>[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppDesign.space3),
                    decoration: BoxDecoration(
                      color: AppDesign.warning.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppDesign.radiusMd),
                      border: Border.all(
                        color: AppDesign.warning.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      widget.warningNote!,
                      style: AppDesign.bodySmall.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDesign.space3),
                ],
                if (widget.extra != null) ...<Widget>[
                  widget.extra!,
                  const SizedBox(height: AppDesign.space3),
                ],
                Text(
                  'Select Reason',
                  style: AppDesign.labelLarge.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppDesign.space2),
                Wrap(
                  spacing: AppDesign.space2,
                  runSpacing: AppDesign.space2,
                  children: _options.map((String option) {
                    return ChoiceChip(
                      label: Text(option),
                      selected: _selected == option,
                      onSelected: (_) => setState(() {
                        _selected = option;
                        _selectionError = null;
                      }),
                    );
                  }).toList(),
                ),
                if (_selectionError != null) ...<Widget>[
                  const SizedBox(height: AppDesign.space2),
                  Text(
                    _selectionError!,
                    style: AppDesign.bodySmall.copyWith(color: colors.error),
                  ),
                ],
                if (isCustom) ...<Widget>[
                  const SizedBox(height: AppDesign.space3),
                  AppTextField(
                    controller: _customCtrl,
                    labelText: widget.reasonLabel,
                    hintText: widget.reasonHint,
                    maxLines: 2,
                    validator: (String? v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter a reason'
                        : null,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelText),
        ),
        FilledButton(
          style: widget.isDangerous
              ? FilledButton.styleFrom(backgroundColor: colors.error)
              : null,
          onPressed: _confirm,
          child: Text(widget.confirmText),
        ),
      ],
    );
  }
}
