import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:hotel_manager/core/models/restaurant_models.dart';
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

  @override
  void dispose() {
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
