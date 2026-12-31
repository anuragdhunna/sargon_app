import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../theme/app_design.dart';
import '../../../../component/buttons/premium_button.dart';
import '../../../../component/cards/app_card.dart';
import '../../../../component/inputs/app_text_field.dart';
import '../../../../core/models/event_models.dart';
import '../../../../core/services/database_service.dart';
import 'package:hotel_manager/core/utils/build_context_ext.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';
import '../../logic/event_cubit.dart';

class HallManagementScreen extends StatefulWidget {
  const HallManagementScreen({super.key});

  static const String routeName = '/settings/halls';

  @override
  State<HallManagementScreen> createState() => _HallManagementScreenState();
}

const bool _kEnableSeed =
    kDebugMode || bool.fromEnvironment('ENABLE_SEED', defaultValue: false);

class _HallManagementScreenState extends State<HallManagementScreen> {
  bool _isSeeding = false;

  @override
  void initState() {
    super.initState();
    _initStreams();
  }

  String _activeHotelId(BuildContext context) {
    final authState = context.read<AuthCubit>().state;
    if (authState is AuthVerified) {
      return authState.hotelId.trim();
    }
    return '';
  }

  void _initStreams() {
    final authState = context.read<AuthCubit>().state;
    final eventCubit = context.read<EventCubit>();
    if (authState is AuthVerified) {
      eventCubit.setHotelId(authState.hotelId);
    }
    eventCubit.streamHalls();
    eventCubit.streamHallFeatures();
  }

  Future<void> _loadSampleData() async {
    final hotelId = _activeHotelId(context);
    if (hotelId.isEmpty || hotelId == 'system') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hotelId.isEmpty
                ? 'Cannot load sample data: no active hotel tenant.'
                : "Cannot load sample data for system tenant ('system'). Switch to a hotel tenant first.",
          ),
          backgroundColor: AppDesign.warning,
        ),
      );
      return;
    }
    setState(() => _isSeeding = true);
    try {
      await DatabaseService().initializeDummyData(hotelId);
      if (!mounted) return;
      _initStreams();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Sample data loaded for tenant '$hotelId'."),
          backgroundColor: AppDesign.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load sample data: $e'),
          backgroundColor: AppDesign.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSeeding = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<EventCubit, EventState>(
      listenWhen: (previous, current) =>
          current.status == EventStatusType.error &&
          (previous.status != EventStatusType.error ||
              previous.message != current.message),
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.message ?? 'Something went wrong.'),
            backgroundColor: AppDesign.error,
          ),
        );
      },
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: AppDesign.neutral50,
          appBar: AppBar(
            title: const Text('Hall Management'),
            backgroundColor: Colors.white,
            elevation: 0,
            titleTextStyle: AppDesign.headlineSmall.copyWith(
              color: AppDesign.neutral900,
              fontWeight: FontWeight.bold,
            ),
            iconTheme: const IconThemeData(color: AppDesign.neutral900),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Halls'),
                Tab(text: 'Features'),
              ],
              labelColor: AppDesign.primaryStart,
              unselectedLabelColor: AppDesign.neutral600,
              indicatorColor: AppDesign.primaryStart,
            ),
          ),
          body: TabBarView(children: [_buildHallsTab(), _buildFeaturesTab()]),
        ),
      ),
    );
  }

  Widget _buildHallsTab() {
    return BlocBuilder<EventCubit, EventState>(
      buildWhen: (previous, current) =>
          previous.halls != current.halls ||
          previous.status != current.status ||
          previous.message != current.message,
      builder: (context, state) {
        Widget body;
        if (state.status == EventStatusType.loading && state.halls.isEmpty) {
          body = const Center(child: CircularProgressIndicator());
        } else if (state.status == EventStatusType.error &&
            state.halls.isEmpty) {
          body = _buildErrorState(
            state.message ?? 'Failed to load halls.',
            () => _initStreams(),
          );
        } else if (state.halls.isEmpty) {
          final hotelId = _activeHotelId(context);
          body = _buildEmptyState(
            Icons.meeting_room_outlined,
            'No halls configured yet',
            hotelId.isEmpty
                ? 'No active hotel tenant found. Tap "Add Hall" to create your first venue.'
                : "No halls found for tenant '$hotelId'. Tap \"Add Hall\" to create your first venue.",
            hotelId: hotelId,
          );
        } else {
          body = ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: state.halls.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) => _HallCard(hall: state.halls[index]),
          );
        }

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: body,
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showHallDialog(context),
            backgroundColor: AppDesign.primaryStart,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text(
              'Add Hall',
              style: TextStyle(color: Colors.white),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFeaturesTab() {
    return BlocBuilder<EventCubit, EventState>(
      buildWhen: (previous, current) =>
          previous.hallFeatures != current.hallFeatures ||
          previous.status != current.status ||
          previous.message != current.message,
      builder: (context, state) {
        Widget body;
        if (state.status == EventStatusType.loading &&
            state.hallFeatures.isEmpty) {
          body = const Center(child: CircularProgressIndicator());
        } else if (state.status == EventStatusType.error &&
            state.hallFeatures.isEmpty) {
          body = _buildErrorState(
            state.message ?? 'Failed to load hall features.',
            () => _initStreams(),
          );
        } else if (state.hallFeatures.isEmpty) {
          final hotelId = _activeHotelId(context);
          body = _buildEmptyState(
            Icons.star_outline,
            'No hall features yet',
            hotelId.isEmpty
                ? 'No active hotel tenant found. Tap "Add Feature" to define amenities like DJ or AV.'
                : "No hall features found for tenant '$hotelId'. Tap \"Add Feature\" to define amenities like DJ or AV.",
            hotelId: hotelId,
          );
        } else {
          body = ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: state.hallFeatures.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _FeatureCard(feature: state.hallFeatures[index]),
          );
        }

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: body,
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showFeatureDialog(context),
            backgroundColor: AppDesign.primaryStart,
            icon: const Icon(Icons.star, color: Colors.white),
            label: const Text(
              'Add Feature',
              style: TextStyle(color: Colors.white),
            ),
          ),
        );
      },
    );
  }

  Widget _buildErrorState(String message, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppDesign.error),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppDesign.bodyMedium.copyWith(color: AppDesign.neutral600),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    IconData icon,
    String title,
    String subtitle, {
    required String hotelId,
  }) {
    final canSeedTenant = hotelId.isNotEmpty && hotelId != 'system';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppDesign.neutral400),
            const SizedBox(height: 12),
            Text(title, style: AppDesign.titleMedium),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppDesign.bodyMedium.copyWith(color: AppDesign.neutral600),
            ),
            if (_kEnableSeed) ...[
              const SizedBox(height: 16),
              if (!canSeedTenant)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    hotelId.isEmpty
                        ? 'Select a hotel tenant to load sample data.'
                        : "Sample data cannot be seeded for tenant 'system'. Switch to a hotel tenant first.",
                    textAlign: TextAlign.center,
                    style: AppDesign.bodySmall.copyWith(
                      color: AppDesign.warning,
                    ),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: (_isSeeding || !canSeedTenant)
                    ? null
                    : _loadSampleData,
                icon: _isSeeding
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.dataset_outlined),
                label: Text(
                  _isSeeding ? 'Loading Sample Data...' : 'Load Sample Data',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showFeatureDialog(BuildContext context, [HallFeature? feature]) {
    showDialog(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<EventCubit>(),
        child: _FeatureDialog(feature: feature),
      ),
    );
  }

  void _showHallDialog(BuildContext context, [Hall? hall]) {
    showDialog(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<EventCubit>(),
        child: _HallDialog(hall: hall),
      ),
    );
  }
}

class _HallCard extends StatelessWidget {
  final Hall hall;

  const _HallCard({required this.hall});

  @override
  Widget build(BuildContext context) {
    final category = hall.category?.trim();
    final hasCategory = category != null && category.isNotEmpty;
    final equipment = hall.includedEquipment;

    return AppCard(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              hall.name,
              style: AppDesign.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            if (hasCategory)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppDesign.primaryStart.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  category,
                  style: AppDesign.bodySmall.copyWith(
                    color: AppDesign.primaryStart,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Capacity: ${hall.capacity} pax\n${hall.description?.isNotEmpty == true ? hall.description : "No description"}',
                style: AppDesign.bodyMedium.copyWith(
                  color: AppDesign.neutral600,
                ),
              ),
              if (equipment.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: equipment
                      .map(
                        (item) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppDesign.neutral100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppDesign.neutral200),
                          ),
                          child: Text(
                            item,
                            style: AppDesign.bodySmall.copyWith(
                              color: AppDesign.neutral700,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
              value: hall.isActive,
              onChanged: (value) {
                context.read<EventCubit>().saveHall(
                  hall.copyWith(isActive: value),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.edit, color: AppDesign.neutral600),
              onPressed: () => _showHallDialog(context, hall),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppDesign.error),
              onPressed: () => _confirmDeleteHall(context, hall),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteHall(BuildContext context, Hall hall) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Hall'),
        content: Text('Delete "${hall.name}"? Existing events keep a reference.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppDesign.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<EventCubit>().saveHall(
        Hall(
          id: hall.id,
          hotelId: hall.hotelId,
          name: hall.name,
          capacity: hall.capacity,
          description: hall.description,
          category: hall.category,
          includedEquipment: hall.includedEquipment,
          featureIds: hall.featureIds,
          isActive: false,
          isDeleted: true,
          createdBy: hall.createdBy,
          createdOn: hall.createdOn,
          updatedBy: hall.updatedBy,
          updatedOn: hall.updatedOn,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete hall: $e'),
          backgroundColor: AppDesign.error,
        ),
      );
    }
  }

  void _showHallDialog(BuildContext context, Hall hall) {
    showDialog(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<EventCubit>(),
        child: _HallDialog(hall: hall),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final HallFeature feature;

  const _FeatureCard({required this.feature});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: AppDesign.neutral50,
          child: Icon(
            _getIconForCode(feature.iconCode),
            color: AppDesign.primaryStart,
          ),
        ),
        title: Text(
          feature.name,
          style: AppDesign.titleMedium.copyWith(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          feature.description ?? 'No description',
          style: AppDesign.bodyMedium.copyWith(color: AppDesign.neutral600),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: AppDesign.error),
          onPressed: () {
            context.read<EventCubit>().deleteHallFeature(feature.id);
          },
        ),
        onTap: () => _showFeatureDialog(context, feature),
      ),
    );
  }

  IconData _getIconForCode(int? code) {
    if (code == null) return Icons.star;
    // Map common icon codes back to their static IconData representations
    // required for flutter web tree-shaking
    if (code == Icons.music_note.codePoint) return Icons.music_note;
    if (code == Icons.celebration.codePoint) return Icons.celebration;
    if (code == Icons.event_seat.codePoint) return Icons.event_seat;
    if (code == Icons.lightbulb.codePoint) return Icons.lightbulb;
    if (code == Icons.camera_alt.codePoint) return Icons.camera_alt;
    if (code == Icons.restaurant.codePoint) return Icons.restaurant;
    return Icons.star;
  }

  void _showFeatureDialog(BuildContext context, HallFeature feature) {
    showDialog(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<EventCubit>(),
        child: _FeatureDialog(feature: feature),
      ),
    );
  }
}

const List<String> _kHallCategoryPresets = [
  'Party Hall',
  'Conference Hall',
  'Banquet Hall',
  'Rooftop / Lawn',
  'Kitty Lounge',
  'Executive Boardroom',
];
const String _kCustomCategoryLabel = 'Other / Custom';
const List<int> _kQuickCapacities = [25, 60, 120, 250, 500];
const List<String> _kEquipmentPresets = [
  'DJ & Sound System',
  'Party / Floral Decor',
  'LED Mood Lighting',
  'Stage',
  'HD Projector & Mics',
  'Live Band Setup',
  'Photography',
  'AC / Power Backup',
  'Valet Parking',
];

class _HallDialog extends StatefulWidget {
  final Hall? hall;

  const _HallDialog({this.hall});

  @override
  State<_HallDialog> createState() => _HallDialogState();
}

class _HallDialogState extends State<_HallDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _capacityController;
  late final TextEditingController _descController;
  late final TextEditingController _customCategoryController;
  late final TextEditingController _customEquipmentController;
  late List<String> _selectedFeatureIds;
  late List<String> _selectedEquipment;
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.hall?.name);
    _capacityController = TextEditingController(
      text: widget.hall?.capacity.toString(),
    );
    _descController = TextEditingController(text: widget.hall?.description);
    _customEquipmentController = TextEditingController();
    _selectedFeatureIds = List.from(widget.hall?.featureIds ?? const []);
    _selectedEquipment = List.from(widget.hall?.includedEquipment ?? const []);

    final existingCategory = widget.hall?.category?.trim();
    if (existingCategory == null || existingCategory.isEmpty) {
      _selectedCategory = null;
      _customCategoryController = TextEditingController();
    } else if (_kHallCategoryPresets.contains(existingCategory)) {
      _selectedCategory = existingCategory;
      _customCategoryController = TextEditingController();
    } else {
      _selectedCategory = _kCustomCategoryLabel;
      _customCategoryController = TextEditingController(text: existingCategory);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _capacityController.dispose();
    _descController.dispose();
    _customCategoryController.dispose();
    _customEquipmentController.dispose();
    super.dispose();
  }

  void _addCustomEquipment() {
    final item = _customEquipmentController.text.trim();
    if (item.isEmpty) return;
    final exists = _selectedEquipment.any(
      (e) => e.toLowerCase() == item.toLowerCase(),
    );
    if (!exists) {
      setState(() => _selectedEquipment.add(item));
    }
    _customEquipmentController.clear();
  }

  Future<void> _saveHall() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a hall name.'),
          backgroundColor: AppDesign.error,
        ),
      );
      return;
    }
    final hotelId = widget.hall?.hotelId ?? context.hotelIdOrNull;
    if (hotelId == null || hotelId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to save hall: hotel session not ready.'),
          backgroundColor: AppDesign.error,
        ),
      );
      return;
    }
    final resolvedCategory = _selectedCategory == _kCustomCategoryLabel
        ? (_customCategoryController.text.trim().isEmpty
              ? null
              : _customCategoryController.text.trim())
        : _selectedCategory;
    try {
      final cubit = context.read<EventCubit>();
      final hall = Hall(
        id: widget.hall?.id ?? cubit.repository.nextId('halls', hotelId: hotelId),
        hotelId: hotelId,
        name: name,
        capacity: int.tryParse(_capacityController.text.trim()) ?? 0,
        description: _descController.text.trim(),
        category: resolvedCategory,
        includedEquipment: _selectedEquipment,
        featureIds: _selectedFeatureIds,
        isActive: widget.hall?.isActive ?? true,
      );
      await cubit.saveHall(hall);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save hall: $e'),
          backgroundColor: AppDesign.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.hall != null;
    final customEquipment = _selectedEquipment
        .where((item) => !_kEquipmentPresets.contains(item))
        .toList();

    return AlertDialog(
      title: Text(isEdit ? 'Edit Hall' : 'Add Hall'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(
                controller: _nameController,
                label: 'Hall Name',
                hint: 'e.g., Grand Ballroom',
              ),
              const SizedBox(height: 16),
              Text(
                'Category',
                style: AppDesign.titleSmall.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [..._kHallCategoryPresets, _kCustomCategoryLabel].map(
                  (preset) {
                    final selected = _selectedCategory == preset;
                    return ChoiceChip(
                      label: Text(preset),
                      selected: selected,
                      onSelected: (isSelected) {
                        setState(() {
                          _selectedCategory = isSelected ? preset : null;
                        });
                      },
                      selectedColor: AppDesign.primaryStart.withValues(
                        alpha: 0.2,
                      ),
                    );
                  },
                ).toList(),
              ),
              if (_selectedCategory == _kCustomCategoryLabel) ...[
                const SizedBox(height: 12),
                AppTextField(
                  controller: _customCategoryController,
                  label: 'Custom Category',
                  hint: 'e.g., Poolside Pavilion',
                ),
              ],
              const SizedBox(height: 16),
              AppTextField(
                controller: _capacityController,
                label: 'Capacity (pax)',
                hint: 'e.g., 500',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 8),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _capacityController,
                builder: (context, value, _) {
                  final current = int.tryParse(value.text.trim());
                  return Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _kQuickCapacities.map((cap) {
                      return ChoiceChip(
                        label: Text('$cap'),
                        selected: current == cap,
                        onSelected: (_) {
                          _capacityController.text = '$cap';
                          _capacityController.selection =
                              TextSelection.collapsed(offset: '$cap'.length);
                        },
                        selectedColor: AppDesign.primaryStart.withValues(
                          alpha: 0.2,
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _descController,
                label: 'Description',
                hint: 'Optional details',
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'Equipment & Amenities',
                style: AppDesign.titleSmall.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _kEquipmentPresets.map((item) {
                  final selected = _selectedEquipment.contains(item);
                  return FilterChip(
                    label: Text(item),
                    selected: selected,
                    onSelected: (isSelected) {
                      setState(() {
                        if (isSelected) {
                          if (!_selectedEquipment.contains(item)) {
                            _selectedEquipment.add(item);
                          }
                        } else {
                          _selectedEquipment.remove(item);
                        }
                      });
                    },
                    selectedColor: AppDesign.primaryStart.withValues(
                      alpha: 0.2,
                    ),
                    checkmarkColor: AppDesign.primaryStart,
                  );
                }).toList(),
              ),
              if (customEquipment.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: customEquipment.map((item) {
                    return InputChip(
                      label: Text(item),
                      onDeleted: () {
                        setState(() => _selectedEquipment.remove(item));
                      },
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
                      controller: _customEquipmentController,
                      label: 'Add custom equipment',
                      hint: 'e.g., Red Carpet',
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _addCustomEquipment,
                    tooltip: 'Add equipment',
                    style: IconButton.styleFrom(
                      backgroundColor: AppDesign.primaryStart,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'Hall Features',
                style: AppDesign.titleSmall.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              BlocBuilder<EventCubit, EventState>(
                builder: (context, state) {
                  if (state.hallFeatures.isEmpty) {
                    return const Text(
                      'No features defined. Add some in the Features tab.',
                    );
                  }
                  return Column(
                    children: state.hallFeatures.map((feature) {
                      return CheckboxListTile(
                        title: Text(feature.name),
                        value: _selectedFeatureIds.contains(feature.id),
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              _selectedFeatureIds.add(feature.id);
                            } else {
                              _selectedFeatureIds.remove(feature.id);
                            }
                          });
                        },
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        PremiumButton.primary(
          label: isEdit ? 'Update' : 'Create',
          onPressed: _saveHall,
        ),
      ],
    );
  }
}

class _FeatureDialog extends StatefulWidget {
  final HallFeature? feature;

  const _FeatureDialog({this.feature});

  @override
  State<_FeatureDialog> createState() => _FeatureDialogState();
}

class _FeatureDialogState extends State<_FeatureDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  int? _selectedIconCode;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.feature?.name);
    _descController = TextEditingController(text: widget.feature?.description);
    _selectedIconCode = widget.feature?.iconCode;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _saveFeature() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a feature name.'),
          backgroundColor: AppDesign.error,
        ),
      );
      return;
    }
    final hotelId = widget.feature?.hotelId ?? context.hotelIdOrNull;
    if (hotelId == null || hotelId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to save feature: hotel session not ready.'),
          backgroundColor: AppDesign.error,
        ),
      );
      return;
    }
    try {
      final cubit = context.read<EventCubit>();
      final feature = HallFeature(
        id:
            widget.feature?.id ??
            cubit.repository.nextId('hall_features', hotelId: hotelId),
        hotelId: hotelId,
        name: name,
        description: _descController.text.trim(),
        iconCode: _selectedIconCode,
      );
      await cubit.saveHallFeature(feature);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save feature: $e'),
          backgroundColor: AppDesign.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.feature != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Feature' : 'Add Feature'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              controller: _nameController,
              label: 'Feature Name',
              hint: 'e.g., DJ System, Stage Decoration',
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _descController,
              label: 'Description',
              hint: 'Optional details',
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Icon', style: AppDesign.labelMedium),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _buildIconOption(Icons.music_note),
                _buildIconOption(Icons.celebration),
                _buildIconOption(Icons.event_seat),
                _buildIconOption(Icons.lightbulb),
                _buildIconOption(Icons.camera_alt),
                _buildIconOption(Icons.restaurant),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        PremiumButton.primary(
          label: isEdit ? 'Update' : 'Create',
          onPressed: _saveFeature,
        ),
      ],
    );
  }

  Widget _buildIconOption(IconData icon) {
    final isSelected = _selectedIconCode == icon.codePoint;
    return GestureDetector(
      onTap: () => setState(() => _selectedIconCode = icon.codePoint),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected ? AppDesign.neutral50 : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppDesign.primaryStart : AppDesign.neutral300,
          ),
        ),
        child: Icon(
          icon,
          color: isSelected ? AppDesign.primaryStart : AppDesign.neutral600,
        ),
      ),
    );
  }
}
