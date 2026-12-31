import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:hotel_manager/component/cards/app_card.dart';
import 'package:hotel_manager/core/models/inventory_models.dart';
import 'package:hotel_manager/core/models/restaurant_models.dart';
import 'package:hotel_manager/features/inventory/stock/logic/inventory_cubit.dart';
import 'package:hotel_manager/features/inventory/stock/logic/inventory_state.dart';
import 'package:hotel_manager/theme/app_design.dart';
import 'package:image_picker/image_picker.dart';
import 'package:hotel_manager/component/buttons/premium_button.dart';
import 'package:hotel_manager/component/inputs/app_text_field.dart';
import 'package:hotel_manager/core/models/recipe_model.dart';
import 'package:hotel_manager/features/settings/presentation/menu/recipe_builder_widget.dart';
import 'package:uuid/uuid.dart';
import 'package:hotel_manager/core/services/storage/image_storage_service.dart';

class MenuFormScreen extends StatefulWidget {
  final String hotelId;
  final MenuItem? existingItem; // null = create mode
  final Future<void> Function(MenuItem) onSave;
  final ImageStorageService? storageService;

  const MenuFormScreen({
    super.key,
    required this.hotelId,
    this.existingItem,
    required this.onSave,
    this.storageService,
  });

  @override
  State<MenuFormScreen> createState() => _MenuFormScreenState();
}

class _MenuFormScreenState extends State<MenuFormScreen> {
  final _formKey = GlobalKey<FormBuilderState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  final _prepTimeController = TextEditingController();

  MenuCategory _category = MenuCategory.mainCourse;
  DietaryType _dietaryType = DietaryType.veg;
  bool _isAvailable = true;
  List<RecipeIngredient> _recipe = [];
  bool _showRecipeError = false;

  // Image Upload
  XFile? _selectedImage;
  String? _currentImageUrl;
  bool _isUploading = false;
  late final ImageStorageService _storageService;

  @override
  void initState() {
    super.initState();
    _storageService = widget.storageService ?? ImageStorageService();
    _priceController.addListener(_onPriceChanged);
    if (widget.existingItem != null) {
      final item = widget.existingItem!;
      _nameController.text = item.name;
      _descController.text = item.description;
      _priceController.text = item.price.toString();
      _prepTimeController.text = item.preparationTimeMinutes.toString();
      _category = item.category;
      _dietaryType = item.dietaryType;
      _isAvailable = item.isAvailable;
      _currentImageUrl = item.imageUrl;
      _recipe = List<RecipeIngredient>.from(item.recipe ?? []);
    }
  }

  void _onPriceChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _priceController.removeListener(_onPriceChanged);
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _prepTimeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _selectedImage = pickedFile;
      });
    }
  }

  double _computeIngredientCost(BuildContext context) {
    List<InventoryItem> inventory = const [];
    try {
      final state = context.read<InventoryCubit>().state;
      if (state is InventoryLoaded) inventory = state.items;
    } catch (_) {
      return 0;
    }
    final invById = {for (final item in inventory) item.id: item};
    double total = 0;
    for (final ing in _recipe) {
      final inv = invById[ing.inventoryItemId];
      if (inv != null) total += ing.quantity * inv.pricePerUnit;
    }
    return total;
  }

  void _save() async {
    if (_formKey.currentState?.saveAndValidate() ?? false) {
      // 1. Validate Recipe
      if (_recipe.isEmpty) {
        setState(() => _showRecipeError = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please add at least 1 ingredient to track inventory'),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      // 2. Block saving loss-making menu items
      final sellingPrice = double.tryParse(_priceController.text) ?? 0.0;
      final ingredientCost = _computeIngredientCost(context);
      if (ingredientCost > sellingPrice) {
        final msg =
            'Selling price (₹${sellingPrice.toStringAsFixed(0)}) is below ingredient cost (₹${ingredientCost.toStringAsFixed(0)}). Increase price or adjust recipe.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: AppDesign.error),
        );
        return;
      }

      if (_isUploading) {
        return;
      }
      setState(() => _isUploading = true);

      try {
        String? imageUrl = _currentImageUrl;

        if (_selectedImage != null) {
          imageUrl = await _storageService.uploadImage(
            _selectedImage!,
            'menu_items',
          );
        }

        final item = MenuItem(
          hotelId: widget.hotelId,
          id: widget.existingItem?.id ?? const Uuid().v4(),
          name: _nameController.text,
          description: _descController.text,
          price: double.tryParse(_priceController.text) ?? 0.0,
          category: _category,
          imageUrl: imageUrl ?? '',
          isAvailable: _isAvailable,
          dietaryType: _dietaryType,
          preparationTimeMinutes: int.tryParse(_prepTimeController.text) ?? 15,
          recipe: _recipe,
        );

        await widget.onSave(item);

        if (mounted) {
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error saving item: $e')));
        }
      } finally {
        if (mounted) {
          setState(() => _isUploading = false);
        }
      }
    } else {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingItem == null ? 'New Menu Item' : 'Edit Menu Item',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: FormBuilder(
          key: _formKey,
          child: Column(
            children: [
              // Image Picker UI
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 150,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                    image: _selectedImage != null
                        ? DecorationImage(
                            image: kIsWeb
                                ? NetworkImage(_selectedImage!.path)
                                : FileImage(File(_selectedImage!.path))
                                      as ImageProvider,
                            fit: BoxFit.cover,
                          )
                        : (_currentImageUrl != null &&
                              _currentImageUrl!.isNotEmpty)
                        ? DecorationImage(
                            image: NetworkImage(_currentImageUrl!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child:
                      (_selectedImage == null &&
                          (_currentImageUrl == null ||
                              _currentImageUrl!.isEmpty))
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo,
                              size: 40,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Tap to add image',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 16),

              AppTextField(
                key: const Key('item_name_field'),
                name: 'name',
                controller: _nameController,
                label: 'Item Name',
                validator: FormBuilderValidators.compose([
                  FormBuilderValidators.required(),
                ]),
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _descController,
                label: 'Description',
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      key: const Key('item_price_field'),
                      name: 'price',
                      controller: _priceController,
                      label: 'Price',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d*'),
                        ),
                      ],
                      validator: FormBuilderValidators.compose([
                        FormBuilderValidators.required(),
                        FormBuilderValidators.numeric(),
                        FormBuilderValidators.min(0),
                      ]),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: AppTextField(
                      name: 'prep_time',
                      controller: _prepTimeController,
                      label: 'Prep Time (min)',
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (v) {
                        if (v == null || v.isEmpty) return null;
                        return FormBuilderValidators.compose([
                          FormBuilderValidators.numeric(),
                          FormBuilderValidators.min(0),
                        ])(v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<MenuCategory>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: MenuCategory.values.map((c) {
                  return DropdownMenuItem(
                    value: c,
                    child: Text(c.name.toUpperCase()),
                  );
                }).toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<DietaryType>(
                initialValue: _dietaryType,
                decoration: const InputDecoration(
                  labelText: 'Dietary Type',
                  border: OutlineInputBorder(),
                ),
                items: DietaryType.values.map((c) {
                  return DropdownMenuItem(value: c, child: Text(c.displayName));
                }).toList(),
                onChanged: (v) => setState(() => _dietaryType = v!),
              ),
              SwitchListTile(
                title: const Text('Available'),
                value: _isAvailable,
                onChanged: (v) => setState(() => _isAvailable = v),
              ),
              const SizedBox(height: 24),

              // Recipe Builder (mandatory for inventory tracking)
              Align(
                alignment: Alignment.centerLeft,
                child: Text.rich(
                  const TextSpan(
                    text: 'Ingredients / Recipe ',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    children: [
                      TextSpan(
                        text: '*',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextSpan(
                        text: ' (Required to track inventory)',
                        style: TextStyle(
                          color: Colors.grey,
                          fontWeight: FontWeight.normal,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              RecipeBuilderWidget(
                initialRecipe: _recipe,
                onChanged: (newRecipe) {
                  setState(() {
                    _recipe = newRecipe;
                    if (_recipe.isNotEmpty) _showRecipeError = false;
                  });
                },
              ),
              if (_showRecipeError && _recipe.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Please add at least 1 ingredient to track inventory',
                      style: TextStyle(color: Colors.red, fontSize: 12),
                    ),
                  ),
                ),

              const SizedBox(height: 16),
              _LiveCostingCard(
                recipe: _recipe,
                sellingPrice: double.tryParse(_priceController.text) ?? 0.0,
              ),

              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: _isUploading
                    ? const Center(child: CircularProgressIndicator())
                    : PremiumButton.primary(
                        label: 'Save Item',
                        onPressed: _save,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveCostingCard extends StatelessWidget {
  const _LiveCostingCard({
    required this.recipe,
    required this.sellingPrice,
  });

  final List<RecipeIngredient> recipe;
  final double sellingPrice;

  List<InventoryItem> _readInventory(BuildContext context) {
    try {
      final state = context.watch<InventoryCubit>().state;
      if (state is InventoryLoaded) return state.items;
    } catch (_) {
      // Fallback when InventoryCubit is absent or not loaded.
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final inventory = _readInventory(context);
    final invById = {for (final item in inventory) item.id: item};
    double ingredientCost = 0;
    for (final ing in recipe) {
      final inv = invById[ing.inventoryItemId];
      if (inv != null) ingredientCost += ing.quantity * inv.pricePerUnit;
    }
    final grossProfit = sellingPrice - ingredientCost;
    final foodCostPct =
        sellingPrice > 0 ? (ingredientCost / sellingPrice) * 100 : 0.0;
    final costColor = foodCostPct > 35
        ? AppDesign.error
        : foodCostPct >= 30
        ? AppDesign.warning
        : AppDesign.success;

    return AppCard(
      padding: const EdgeInsets.all(AppDesign.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calculate_outlined, size: 18),
              const SizedBox(width: AppDesign.space2),
              Text(
                'Live Costing',
                style: AppDesign.titleSmall.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDesign.space3),
          Wrap(
            spacing: AppDesign.space4,
            runSpacing: AppDesign.space2,
            children: [
              _CostStat(
                label: 'Ingredient Cost',
                value: '₹${ingredientCost.toStringAsFixed(0)}',
              ),
              _CostStat(
                label: 'Selling Price',
                value: '₹${sellingPrice.toStringAsFixed(0)}',
              ),
              _CostStat(
                label: 'Gross Profit',
                value: '₹${grossProfit.toStringAsFixed(0)}',
                color: grossProfit >= 0 ? AppDesign.success : AppDesign.error,
              ),
              _CostStat(
                label: 'Food Cost %',
                value: '${foodCostPct.toStringAsFixed(1)}%',
                color: costColor,
              ),
            ],
          ),
          if (ingredientCost > sellingPrice) ...[
            const SizedBox(height: AppDesign.space3),
            Text(
              'Selling price (₹${sellingPrice.toStringAsFixed(0)}) is below ingredient cost (₹${ingredientCost.toStringAsFixed(0)}). Increase price or adjust recipe.',
              style: AppDesign.bodySmall.copyWith(
                color: AppDesign.error,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CostStat extends StatelessWidget {
  const _CostStat({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppDesign.labelSmall.copyWith(color: AppDesign.neutral500),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppDesign.bodyMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: color ?? AppDesign.neutral900,
          ),
        ),
      ],
    );
  }
}
