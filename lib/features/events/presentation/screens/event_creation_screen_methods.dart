// ignore_for_file: invalid_use_of_protected_member

part of 'event_creation_screen.dart';

extension _EventCreationScreenMethods on _EventCreationScreenState {
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: AppDesign.titleMedium.copyWith(
          fontWeight: FontWeight.bold,
          color: AppDesign.primaryStart,
        ),
      ),
    );
  }

  Widget _buildDatePicker() {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _selectedDate,
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 365)),
        );
        if (picked != null && mounted) {
          setState(() => _selectedDate = picked);
          _checkAvailability();
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppDesign.neutral200),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, color: AppDesign.primaryStart),
            const SizedBox(width: 12),
            Text(
              DateFormat('EEEE, MMM dd, yyyy').format(_selectedDate),
              style: AppDesign.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimePickers() {
    return Row(
      children: [
        Expanded(
          child: _buildTimeTile(
            'Start',
            _startTime,
            (t) => setState(() => _startTime = t),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildTimeTile(
            'End',
            _endTime,
            (t) => setState(() => _endTime = t),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeTile(
    String label,
    TimeOfDay time,
    Function(TimeOfDay) onSelect,
  ) {
    return InkWell(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: time,
        );
        if (picked != null) {
          onSelect(picked);
          _checkAvailability();
        }
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppDesign.neutral200),
        ),
        child: Column(
          children: [
            Text(label, style: AppDesign.bodySmall),
            const SizedBox(height: 4),
            Text(
              time.format(context),
              style: AppDesign.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaxRuleDropdown(EventState state) {
    final taxRules = state.eventTaxRules;
    if (taxRules.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppDesign.neutral100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          'No tax rules configured. Please add one in Settings > Taxes.',
          style: AppDesign.bodySmall.copyWith(color: AppDesign.neutral600),
        ),
      );
    }

    return AppDropdown<String>(
      label: 'Initial Tax Rule',
      initialValue: _selectedTaxRuleId,
      items: taxRules
          .map((r) => DropdownMenuItem(value: r.id, child: Text(r.name)))
          .toList(),
      onChanged: (val) => setState(() => _selectedTaxRuleId = val),
    );
  }

  Widget _buildDynamicFeaturesSection(EventState state) {
    final availableFeatureIds = state.halls
        .where((h) => _selectedHallIds.contains(h.id))
        .expand((h) => h.featureIds)
        .toSet();

    if (availableFeatureIds.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text('No additional hall features for selected halls.'),
      );
    }

    final features = state.hallFeatures
        .where((f) => availableFeatureIds.contains(f.id))
        .toList();

    return AppCard(
      child: Column(
        children: features.map((feature) {
          final selectionIndex = _featureSelections.indexWhere(
            (s) => s.featureId == feature.id,
          );
          final isSelected =
              selectionIndex != -1 &&
              _featureSelections[selectionIndex].isSelected;
          final arrangement = selectionIndex != -1
              ? _featureSelections[selectionIndex].arrangement ?? 'customer'
              : 'customer';

          return Column(
            children: [
              if (features.indexOf(feature) != 0) const Divider(height: 32),
              SwitchListTile(
                value: isSelected,
                onChanged: (val) {
                  setState(() {
                    if (selectionIndex != -1) {
                      _featureSelections[selectionIndex] =
                          _featureSelections[selectionIndex].copyWith(
                            isSelected: val,
                          );
                    } else {
                      _featureSelections.add(
                        EventFeatureSelection(
                          featureId: feature.id,
                          isSelected: val,
                          arrangement: 'customer',
                        ),
                      );
                    }
                  });
                },
                title: Text(feature.name, style: AppDesign.bodyLarge),
                subtitle: Text(
                  feature.description ??
                      (isSelected ? 'Requested' : 'Not Required'),
                  style: AppDesign.bodySmall,
                ),
                activeThumbColor: AppDesign.primaryStart,
                contentPadding: EdgeInsets.zero,
              ),
              if (isSelected) ...[
                const SizedBox(height: 8),
                AppDropdown<String>(
                  label: 'Arranged By',
                  initialValue: arrangement,
                  items: const [
                    DropdownMenuItem(
                      value: 'customer',
                      child: Text('Customer'),
                    ),
                    DropdownMenuItem(
                      value: 'management',
                      child: Text('Management'),
                    ),
                  ],
                  onChanged: (val) {
                    setState(() {
                      if (selectionIndex != -1) {
                        _featureSelections[selectionIndex] =
                            _featureSelections[selectionIndex].copyWith(
                              arrangement: val,
                            );
                      }
                    });
                  },
                ),
              ],
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildConflictWarning() {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.red),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Conflict Detected: Selected halls already booked for this time.',
              style: AppDesign.bodyMedium.copyWith(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
