import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../theme/app_design.dart';

/// Reusable theme-aware date and time picker input field.
///
/// When [value] is `null`, renders [hint] cleanly without silently
/// pre-filling the current date or time.
class AppDateTimePicker extends StatelessWidget {
  /// Currently selected date and time, or `null` when unset.
  final DateTime? value;

  /// Label displayed above the field.
  final String label;

  /// Placeholder text displayed when [value] is `null`.
  final String? hint;

  /// Whether a selection is required (appends `*` to [label]).
  final bool isRequired;

  /// Optional validation error message shown below the field.
  final String? errorText;

  /// Earliest selectable date.
  final DateTime? firstDate;

  /// Latest selectable date.
  final DateTime? lastDate;

  /// Called with the combined date and time after the user completes selection.
  final ValueChanged<DateTime> onChanged;

  /// Optional formatter for displaying [value].
  final DateFormat? dateFormat;

  /// Optional callback invoked when the user taps the clear icon (shown only
  /// when [value] is non-null).
  final VoidCallback? onClear;

  static final DateFormat _defaultFormat = DateFormat('EEE, MMM d, y • h:mm a');

  /// Creates an [AppDateTimePicker].
  const AppDateTimePicker({
    super.key,
    required this.value,
    required this.label,
    required this.onChanged,
    this.hint,
    this.isRequired = false,
    this.errorText,
    this.firstDate,
    this.lastDate,
    this.dateFormat,
    this.onClear,
  });

  Future<void> _pick(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime effectiveFirst =
        firstDate ?? DateTime(now.year - 1, now.month, now.day);
    final DateTime effectiveLast =
        lastDate ?? DateTime(now.year + 2, now.month, now.day);

    DateTime initial = value ?? now;
    if (initial.isBefore(effectiveFirst)) initial = effectiveFirst;
    if (initial.isAfter(effectiveLast)) initial = effectiveLast;

    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: effectiveFirst,
      lastDate: effectiveLast,
    );
    if (pickedDate == null || !context.mounted) return;

    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(value ?? now),
    );
    if (pickedTime == null) return;

    onChanged(
      DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool hasError = errorText != null && errorText!.isNotEmpty;
    final bool hasValue = value != null;
    final String displayText = hasValue
        ? (dateFormat ?? _defaultFormat).format(value!)
        : (hint ?? 'Select date & time');

    final Color borderColor = hasError ? colors.error : AppDesign.neutral300;
    final Color textColor = hasValue ? colors.onSurface : AppDesign.neutral400;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        RichText(
          text: TextSpan(
            text: label,
            style: AppDesign.labelLarge.copyWith(
              fontWeight: FontWeight.w500,
              color: colors.onSurfaceVariant,
            ),
            children: isRequired
                ? <InlineSpan>[
                    TextSpan(
                      text: ' *',
                      style: TextStyle(color: colors.error),
                    ),
                  ]
                : const <InlineSpan>[],
          ),
        ),
        const SizedBox(height: AppDesign.space2),
        InkWell(
          onTap: () => _pick(context),
          borderRadius: BorderRadius.circular(AppDesign.radiusMd),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDesign.space3,
              vertical: AppDesign.space3,
            ),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppDesign.radiusMd),
              border: Border.all(
                color: borderColor,
                width: hasError ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: hasError ? colors.error : AppDesign.neutral500,
                ),
                const SizedBox(width: AppDesign.space2),
                Expanded(
                  child: Text(
                    displayText,
                    textAlign: TextAlign.start,
                    maxLines: 1,
                    style: AppDesign.bodyMedium.copyWith(color: textColor),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (hasValue && onClear != null)
                  GestureDetector(
                    onTap: onClear,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.only(left: AppDesign.space1),
                      child: Icon(
                        Icons.close,
                        size: 18,
                        color: AppDesign.neutral500,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.arrow_drop_down,
                    size: 20,
                    color: AppDesign.neutral500,
                  ),
              ],
            ),
          ),
        ),
        if (hasError) ...<Widget>[
          const SizedBox(height: AppDesign.space1),
          Padding(
            padding: const EdgeInsets.only(left: AppDesign.space3),
            child: Text(
              errorText!,
              style: AppDesign.bodySmall.copyWith(color: colors.error),
            ),
          ),
        ],
      ],
    );
  }
}
