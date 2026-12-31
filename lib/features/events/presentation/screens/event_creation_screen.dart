import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_manager/core/utils/build_context_ext.dart';
import 'package:intl/intl.dart';
import '../../../../component/buttons/premium_button.dart';
import '../../../../component/cards/app_card.dart';
import '../../../../component/inputs/app_dropdown.dart';
import '../../../../component/inputs/app_phone_field.dart';
import '../../../../component/inputs/app_text_field.dart';
import '../../../../core/models/models.dart';
import '../../../../theme/app_design.dart';
import '../../logic/event_cubit.dart';
import '../widgets/event_form_widgets.dart';
import '../widgets/event_quick_selectors.dart';

part 'event_creation_screen_methods.dart';

class EventCreationScreen extends StatefulWidget {
  final PrivateEvent? event;
  const EventCreationScreen({super.key, this.event});

  @override
  State<EventCreationScreen> createState() => _EventCreationScreenState();
}

class _EventCreationScreenState extends State<EventCreationScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameController = TextEditingController();
  final _guestNameController = TextEditingController();
  final _guestPhoneController = TextEditingController();
  final _paxController = TextEditingController(text: '0');
  final _basePriceController = TextEditingController(text: '0');
  final _perPaxRateController = TextEditingController(text: '0');
  final _foodNotesController = TextEditingController();
  final _customVenueController = TextEditingController();

  // State
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 10, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 14, minute: 0);
  final List<String> _selectedHallIds = [];
  final List<String> _selectedMenuItemIds = [];
  PricingCategory _pricingCategory = PricingCategory.package;
  String? _selectedTaxRuleId;
  List<PrivateEvent> _conflicts = [];
  List<EventFeatureSelection> _featureSelections = [];

  // Indian hospitality / quick-select fields
  String? _eventType;
  String? _foodSource;
  String? _seatingLayout;
  List<String> _customAddOns = [];

  bool get _showMenuSelector =>
      _foodSource == 'inHouse' || _foodSource == 'mixed';

  @override
  void initState() {
    super.initState();
    final cubit = context.read<EventCubit>();
    cubit.fetchHalls();
    cubit.streamHallFeatures();
    cubit.streamMenuItems();
    cubit.streamVendors();
    cubit.fetchEventTaxRules();

    final existing = widget.event;
    if (existing != null) {
      _nameController.text = existing.name;
      _guestNameController.text = existing.guestName;
      _guestPhoneController.text = existing.guestPhone;
      _paxController.text = existing.expectedPax.toString();
      _basePriceController.text = existing.pricing.basePrice.toString();
      _perPaxRateController.text = existing.pricing.perPaxRate.toString();
      _selectedDate = existing.date;
      _pricingCategory = existing.pricing.category;
      _selectedTaxRuleId = existing.pricing.taxRuleId;
      _selectedHallIds.addAll(existing.hallIds);
      _selectedMenuItemIds.addAll(existing.menuItemIds);

      final startTimeParts = existing.startTime.split(':');
      _startTime = TimeOfDay(
        hour: int.parse(startTimeParts[0]),
        minute: int.parse(startTimeParts[1]),
      );
      final endTimeParts = existing.endTime.split(':');
      _endTime = TimeOfDay(
        hour: int.parse(endTimeParts[0]),
        minute: int.parse(endTimeParts[1]),
      );
      _featureSelections = List.from(existing.featureSelections);
      _eventType = existing.eventType;
      _foodSource = existing.foodSource;
      _foodNotesController.text = existing.foodNotes ?? '';
      _customVenueController.text = existing.customVenueName ?? '';
      _seatingLayout = existing.seatingLayout;
      _customAddOns = List<String>.from(existing.customAddOns);

      WidgetsBinding.instance.addPostFrameCallback((_) => _checkAvailability());
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _guestNameController.dispose();
    _guestPhoneController.dispose();
    _paxController.dispose();
    _basePriceController.dispose();
    _perPaxRateController.dispose();
    _foodNotesController.dispose();
    _customVenueController.dispose();
    super.dispose();
  }

  void _checkAvailability() {
    final cubit = context.read<EventCubit>();
    final conflicts = cubit.getConflictsForDate(
      date: _selectedDate,
      startTime: _formatTime(_startTime),
      endTime: _formatTime(_endTime),
      hallIds: _selectedHallIds,
      excludeEventId: widget.event?.id,
    );
    setState(() => _conflicts = conflicts);
  }

  String _formatTime(TimeOfDay time) {
    return '${time.hour}:${time.minute.toString().padLeft(2, "0")}';
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.event != null;
    return Scaffold(
      backgroundColor: AppDesign.neutral50,
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Event' : 'Schedule New Event'),
      ),
      body: BlocConsumer<EventCubit, EventState>(
        listener: (context, state) {
          if (state.status == EventStatusType.error) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message ?? 'Unknown error')),
            );
          }
        },
        builder: (context, state) {
          return Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_conflicts.isNotEmpty) _buildConflictWarning(),
                  _buildSectionTitle('Event Details'),
                  AppTextField(
                    controller: _nameController,
                    label: 'Event Name',
                    hint: 'e.g., Annual Gala, Sharma Kitty Party',
                  ),
                  const SizedBox(height: 16),
                  Text('Event Type', style: AppDesign.labelLarge),
                  const SizedBox(height: 8),
                  EventTypeSelector(
                    value: _eventType,
                    onChanged: (val) => setState(() => _eventType = val),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          controller: _guestNameController,
                          label: 'Contact Person',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppPhoneField(
                          controller: _guestPhoneController,
                          label: 'Phone',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Scheduling'),
                  _buildDatePicker(),
                  const SizedBox(height: 16),
                  _buildTimePickers(),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Hall & Venue Selection'),
                  HallSelector(
                    halls: state.halls,
                    selectedHallIds: _selectedHallIds,
                    onSelectionChanged: (id, selected) {
                      setState(() {
                        if (selected) {
                          _selectedHallIds.add(id);
                        } else {
                          _selectedHallIds.remove(id);
                        }
                      });
                      _checkAvailability();
                    },
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _customVenueController,
                    label: 'Custom Venue / Lawn Name (Optional)',
                    hint: 'Use if desired hall or lawn is not listed above',
                  ),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Food & Catering'),
                  FoodSourceSelector(
                    foodSource: _foodSource,
                    onSourceChanged: (val) => setState(() => _foodSource = val),
                    notesController: _foodNotesController,
                  ),
                  if (_showMenuSelector) ...[
                    const SizedBox(height: 16),
                    Text('Menu Selection', style: AppDesign.labelLarge),
                    const SizedBox(height: 8),
                    MenuSelector(
                      items: state.menuItems,
                      selectedMenuItemIds: _selectedMenuItemIds,
                      onSelectionChanged: (id, selected) {
                        setState(() {
                          if (selected) {
                            _selectedMenuItemIds.add(id);
                          } else {
                            _selectedMenuItemIds.remove(id);
                          }
                        });
                      },
                    ),
                  ],
                  const SizedBox(height: 24),
                  _buildSectionTitle('Seating Layout'),
                  SeatingLayoutSelector(
                    value: _seatingLayout,
                    onChanged: (val) => setState(() => _seatingLayout = val),
                  ),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Pricing & Guests'),
                  QuickPaxChips(
                    currentPax: int.tryParse(_paxController.text) ?? 0,
                    onSelected: (pax) {
                      setState(() => _paxController.text = pax.toString());
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          controller: _paxController,
                          label: 'Expected Pax',
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppDropdown<PricingCategory>(
                          label: 'Pricing Model',
                          initialValue: _pricingCategory,
                          items: PricingCategory.values
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c.name),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _pricingCategory = val);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildTaxRuleDropdown(state),
                  const SizedBox(height: 16),
                  if (_pricingCategory == PricingCategory.package ||
                      _pricingCategory == PricingCategory.hybrid)
                    AppTextField(
                      controller: _basePriceController,
                      label: 'Base Package Price',
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                    ),
                  if (_pricingCategory == PricingCategory.perPax ||
                      _pricingCategory == PricingCategory.hybrid) ...[
                    const SizedBox(height: 16),
                    AppTextField(
                      controller: _perPaxRateController,
                      label: 'Rate Per Pax',
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                  const SizedBox(height: 24),
                  _buildSectionTitle('Add-ons & Customizations'),
                  EventAddOnsSelector(
                    selectedAddOns: _customAddOns,
                    onChanged: (items) => setState(() => _customAddOns = items),
                  ),
                  const SizedBox(height: 16),
                  _buildDynamicFeaturesSection(state),
                  const SizedBox(height: 24),
                  QuoteEstimator(
                    pax: int.tryParse(_paxController.text) ?? 0,
                    basePrice:
                        double.tryParse(_basePriceController.text) ?? 0.0,
                    perPaxRate:
                        double.tryParse(_perPaxRateController.text) ?? 0.0,
                    category: _pricingCategory,
                  ),
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: PremiumButton.secondary(
                          label: 'Save as Draft',
                          onPressed: () =>
                              _validateAndSubmit(state.halls, isDraft: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: PremiumButton.primary(
                          label: isEditing ? 'Update Event' : 'Create Event',
                          onPressed: () =>
                              _validateAndSubmit(state.halls, isDraft: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _validateAndSubmit(
    List<Hall> halls, {
    required bool isDraft,
  }) async {
    if (!_formKey.currentState!.validate()) return;
    final customVenue = _customVenueController.text.trim();
    if (_selectedHallIds.isEmpty && customVenue.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select at least one hall or enter a custom venue.'),
        ),
      );
      return;
    }

    final pax = int.tryParse(_paxController.text) ?? 0;
    final totalCapacity = halls
        .where((h) => _selectedHallIds.contains(h.id))
        .fold(0, (sum, h) => sum + h.capacity);

    final cubit = context.read<EventCubit>();
    final foodNotes = _foodNotesController.text.trim();
    final event = PrivateEvent(
      hotelId: context.hotelId,
      id:
          widget.event?.id ??
          cubit.repository.nextId('events', hotelId: context.hotelId),
      name: _nameController.text.trim(),
      guestName: _guestNameController.text.trim(),
      guestPhone: _guestPhoneController.text.trim(),
      date: _selectedDate,
      startTime: _formatTime(_startTime),
      endTime: _formatTime(_endTime),
      hallIds: _selectedHallIds,
      menuItemIds: _showMenuSelector ? _selectedMenuItemIds : const [],
      expectedPax: pax,
      status: isDraft ? EventStatus.draft : EventStatus.confirmed,
      pricing: EventPricing(
        category: _pricingCategory,
        taxRuleId: _selectedTaxRuleId,
        basePrice: double.tryParse(_basePriceController.text) ?? 0.0,
        perPaxRate: double.tryParse(_perPaxRateController.text) ?? 0.0,
        addOns: widget.event?.pricing.addOns ?? const [],
        manualPrice: widget.event?.pricing.manualPrice,
      ),
      createdOn: widget.event?.createdOn ?? DateTime.now(),
      createdBy: widget.event?.createdBy,
      advancePayment: widget.event?.advancePayment ?? 0.0,
      notes: widget.event?.notes,
      featureSelections: _featureSelections,
      eventType: _eventType,
      foodSource: _foodSource,
      foodNotes: foodNotes.isEmpty ? null : foodNotes,
      customVenueName: customVenue.isEmpty ? null : customVenue,
      seatingLayout: _seatingLayout,
      customAddOns: _customAddOns,
    );

    final equipmentConflicts = cubit.checkEquipmentConflicts(event);
    var forceSave = false;
    if (!isDraft && (_conflicts.isNotEmpty || equipmentConflicts.isNotEmpty)) {
      final hasHallConflicts = _conflicts.isNotEmpty;
      final hasEquipmentConflicts = equipmentConflicts.isNotEmpty;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Scheduling Conflict'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasHallConflicts)
                Text(
                  'The following halls are already booked: ${_conflicts.map((c) => c.name).join(", ")}.',
                ),
              if (hasHallConflicts && hasEquipmentConflicts)
                const SizedBox(height: 12),
              if (hasEquipmentConflicts) ...[
                const Text(
                  'Equipment / add-on conflicts:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                ...equipmentConflicts.map((w) => Text('• $w')),
              ],
              const SizedBox(height: 12),
              const Text('Do you still want to proceed?'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Proceed'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
      forceSave = true;
    }

    if (_selectedHallIds.isNotEmpty && pax > totalCapacity) {
      if (!mounted) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Capacity Warning'),
          content: Text(
            'The expected guest count ($pax) exceeds the total capacity of selected halls ($totalCapacity). Do you still want to proceed?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Proceed'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }

    if (!mounted) return;
    await cubit.saveEvent(event, forceSave: forceSave);
    if (!mounted) return;
    if (cubit.state.status == EventStatusType.error) return;
    context.pop();
  }
}
