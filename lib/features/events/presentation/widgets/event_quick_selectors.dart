import 'package:flutter/material.dart';
import '../../../../component/inputs/app_text_field.dart';
import '../../../../theme/app_design.dart';

/// Quick-select chips for common Indian society & hospitality event types,
/// with an inline manual "Other / Custom" text field fallback.
class EventTypeSelector extends StatefulWidget {
  static const List<String> presets = [
    'Kitty Party',
    'Corporate Conference',
    'Birthday',
    'Engagement',
    'Wedding / Sangeet',
    'Anniversary',
    'Reception',
    'Pooja / Havan',
    'Farewell',
  ];

  final String? value;
  final ValueChanged<String?> onChanged;

  const EventTypeSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  State<EventTypeSelector> createState() => _EventTypeSelectorState();
}

class _EventTypeSelectorState extends State<EventTypeSelector> {
  static const String _otherLabel = 'Other / Custom';
  late bool _isCustom;
  late final TextEditingController _customController;

  @override
  void initState() {
    super.initState();
    final initial = widget.value?.trim();
    _isCustom =
        initial != null &&
        initial.isNotEmpty &&
        !EventTypeSelector.presets.contains(initial);
    _customController = TextEditingController(text: _isCustom ? initial : '');
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...EventTypeSelector.presets.map((preset) {
              final selected = !_isCustom && widget.value == preset;
              return ChoiceChip(
                label: Text(preset),
                selected: selected,
                selectedColor: AppDesign.primaryStart.withValues(alpha: 0.18),
                onSelected: (isSelected) {
                  setState(() => _isCustom = false);
                  widget.onChanged(isSelected ? preset : null);
                },
              );
            }),
            ChoiceChip(
              label: const Text(_otherLabel),
              selected: _isCustom,
              selectedColor: AppDesign.primaryStart.withValues(alpha: 0.18),
              onSelected: (isSelected) {
                setState(() => _isCustom = isSelected);
                if (isSelected) {
                  final custom = _customController.text.trim();
                  widget.onChanged(custom.isEmpty ? null : custom);
                } else {
                  widget.onChanged(null);
                }
              },
            ),
          ],
        ),
        if (_isCustom) ...[
          const SizedBox(height: 12),
          AppTextField(
            controller: _customController,
            label: 'Custom Event Type',
            hint: 'e.g., Baby Shower, Society AGM, Alumni Meet',
            onChanged: (val) {
              final trimmed = val?.trim();
              widget.onChanged(
                (trimmed == null || trimmed.isEmpty) ? null : trimmed,
              );
            },
          ),
        ],
      ],
    );
  }
}

/// One-tap guest count (pax) presets for quick event entry.
class QuickPaxChips extends StatelessWidget {
  static const List<int> presets = [25, 50, 100, 150, 250, 500];

  final int currentPax;
  final ValueChanged<int> onSelected;

  const QuickPaxChips({
    super.key,
    required this.currentPax,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: presets.map((pax) {
        return ChoiceChip(
          label: Text('$pax pax'),
          selected: currentPax == pax,
          selectedColor: AppDesign.primaryStart.withValues(alpha: 0.18),
          onSelected: (_) => onSelected(pax),
        );
      }).toList(),
    );
  }
}

/// One-tap food source selector with optional caterer/dietary notes field.
class FoodSourceSelector extends StatelessWidget {
  static const List<({String value, String label})> options = [
    (value: 'inHouse', label: 'In-House Hotel'),
    (value: 'outside', label: 'Outside Catering'),
    (value: 'mixed', label: 'Mixed (Both)'),
    (value: 'none', label: 'Venue Only'),
  ];

  final String? foodSource;
  final ValueChanged<String> onSourceChanged;
  final TextEditingController notesController;

  const FoodSourceSelector({
    super.key,
    required this.foodSource,
    required this.onSourceChanged,
    required this.notesController,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((opt) {
            return ChoiceChip(
              label: Text(opt.label),
              selected: foodSource == opt.value,
              selectedColor: AppDesign.primaryStart.withValues(alpha: 0.18),
              onSelected: (_) => onSourceChanged(opt.value),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        AppTextField(
          controller: notesController,
          label: 'Dietary / Caterer Notes (Optional)',
          hint: 'e.g., Jain / Pure Veg / Non-Veg / outside caterer name',
          maxLines: 2,
        ),
      ],
    );
  }
}

/// Quick-select chips for seating layout with inline "Other / Custom" fallback.
class SeatingLayoutSelector extends StatefulWidget {
  static const List<String> presets = [
    'Round Tables',
    'Theatre',
    'U-Shape',
    'Classroom',
    'Buffet / Standing',
  ];

  final String? value;
  final ValueChanged<String?> onChanged;

  const SeatingLayoutSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  State<SeatingLayoutSelector> createState() => _SeatingLayoutSelectorState();
}

class _SeatingLayoutSelectorState extends State<SeatingLayoutSelector> {
  static const String _otherLabel = 'Other / Custom';
  late bool _isCustom;
  late final TextEditingController _customController;

  @override
  void initState() {
    super.initState();
    final initial = widget.value?.trim();
    _isCustom =
        initial != null &&
        initial.isNotEmpty &&
        !SeatingLayoutSelector.presets.contains(initial);
    _customController = TextEditingController(text: _isCustom ? initial : '');
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...SeatingLayoutSelector.presets.map((preset) {
              final selected = !_isCustom && widget.value == preset;
              return ChoiceChip(
                label: Text(preset),
                selected: selected,
                selectedColor: AppDesign.primaryStart.withValues(alpha: 0.18),
                onSelected: (isSelected) {
                  setState(() => _isCustom = false);
                  widget.onChanged(isSelected ? preset : null);
                },
              );
            }),
            ChoiceChip(
              label: const Text(_otherLabel),
              selected: _isCustom,
              selectedColor: AppDesign.primaryStart.withValues(alpha: 0.18),
              onSelected: (isSelected) {
                setState(() => _isCustom = isSelected);
                if (isSelected) {
                  final custom = _customController.text.trim();
                  widget.onChanged(custom.isEmpty ? null : custom);
                } else {
                  widget.onChanged(null);
                }
              },
            ),
          ],
        ),
        if (_isCustom) ...[
          const SizedBox(height: 12),
          AppTextField(
            controller: _customController,
            label: 'Custom Seating Layout',
            hint: 'e.g., Mixed cocktail + VIP lounge tables',
            onChanged: (val) {
              final trimmed = val?.trim();
              widget.onChanged(
                (trimmed == null || trimmed.isEmpty) ? null : trimmed,
              );
            },
          ),
        ],
      ],
    );
  }
}

/// Multi-select add-ons / customization chips with inline custom requirement entry.
class EventAddOnsSelector extends StatefulWidget {
  static const List<String> presets = [
    'Decorations',
    'DJ & Sound',
    'Lighting',
    'Stage',
    'Projector & Mic',
    'Photography',
    'AC / Power Backup',
    'Valet / Parking',
  ];

  final List<String> selectedAddOns;
  final ValueChanged<List<String>> onChanged;

  const EventAddOnsSelector({
    super.key,
    required this.selectedAddOns,
    required this.onChanged,
  });

  @override
  State<EventAddOnsSelector> createState() => _EventAddOnsSelectorState();
}

class _EventAddOnsSelectorState extends State<EventAddOnsSelector> {
  final TextEditingController _customController = TextEditingController();

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  void _togglePreset(String item, bool selected) {
    final updated = List<String>.from(widget.selectedAddOns);
    if (selected) {
      if (!updated.contains(item)) updated.add(item);
    } else {
      updated.remove(item);
    }
    widget.onChanged(updated);
  }

  void _addCustom() {
    final trimmed = _customController.text.trim();
    if (trimmed.isEmpty) return;
    final exists = widget.selectedAddOns.any(
      (e) => e.toLowerCase() == trimmed.toLowerCase(),
    );
    if (!exists) {
      widget.onChanged([...widget.selectedAddOns, trimmed]);
    }
    _customController.clear();
  }

  void _removeItem(String item) {
    final updated = List<String>.from(widget.selectedAddOns)..remove(item);
    widget.onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final customItems = widget.selectedAddOns
        .where((item) => !EventAddOnsSelector.presets.contains(item))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: EventAddOnsSelector.presets.map((preset) {
            final isSelected = widget.selectedAddOns.contains(preset);
            return FilterChip(
              label: Text(preset),
              selected: isSelected,
              selectedColor: AppDesign.primaryStart.withValues(alpha: 0.18),
              checkmarkColor: AppDesign.primaryStart,
              onSelected: (selected) => _togglePreset(preset, selected),
            );
          }).toList(),
        ),
        if (customItems.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: customItems.map((item) {
              return InputChip(
                label: Text(item),
                onDeleted: () => _removeItem(item),
                backgroundColor: AppDesign.primaryStart.withValues(alpha: 0.08),
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: AppTextField(
                controller: _customController,
                label: 'Custom Requirement',
                hint: 'Add custom requirement',
                textInputAction: TextInputAction.done,
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              width: 48,
              child: IconButton.filledTonal(
                onPressed: _addCustom,
                icon: const Icon(Icons.add),
                tooltip: 'Add requirement',
              ),
            ),
          ],
        ),
      ],
    );
  }
}
