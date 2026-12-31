import 'package:flutter/material.dart';
import 'package:hotel_manager/component/cards/app_card.dart';
import 'package:hotel_manager/core/models/restaurant_models.dart';
import 'package:hotel_manager/theme/app_design.dart';

/// Reusable menu item card widget for displaying menu items in a grid
class MenuItemCard extends StatelessWidget {
  final MenuItem item;
  final VoidCallback onTap;
  final int quantityInCart;
  final VoidCallback? onQuickAdd;
  final VoidCallback? onQuickRemove;
  final VoidCallback? onEdit;

  const MenuItemCard({
    super.key,
    required this.item,
    required this.onTap,
    this.quantityInCart = 0,
    this.onQuickAdd,
    this.onQuickRemove,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final inCart = quantityInCart > 0;
    return GestureDetector(
      onLongPress: onEdit,
      child: Stack(
        children: [
          AppCard(
            padding: EdgeInsets.zero,
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Fixed-height Image for consistent grid size
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                      child: SizedBox(
                        height: 120,
                        width: double.infinity,
                        child: item.imageUrl.trim().isEmpty ||
                                item.imageUrl.contains('placeholder')
                            ? _buildImageFallback()
                            : Image.network(
                                item.imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    _buildImageFallback(),
                              ),
                      ),
                    ),
                    if (onEdit != null)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Material(
                          color: Colors.white.withOpacity(0.9),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: onEdit,
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Icon(
                                Icons.tune,
                                size: 16,
                                color: AppDesign.neutral700,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

                // Content
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppDesign.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        item.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppDesign.bodySmall.copyWith(
                          height: 1.3,
                          color: AppDesign.neutral500,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '₹${item.price}',
                            style: AppDesign.titleMedium.copyWith(
                              color: AppDesign.primaryStart,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          // Inline stepper when in cart and quick-add enabled, else + button
                          if (onQuickAdd != null && inCart)
                            _buildStepper()
                          else
                            _buildAddButton(),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (onQuickAdd != null && inCart)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppDesign.primaryStart.withOpacity(0.7),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildImageFallback() {
    return Container(
      color: AppDesign.neutral100,
      child: Center(
        child: Icon(
          _categoryIcon(item.category),
          size: 36,
          color: AppDesign.neutral400,
        ),
      ),
    );
  }

  IconData _categoryIcon(MenuCategory category) {
    switch (category) {
      case MenuCategory.starter:
        return Icons.tapas;
      case MenuCategory.mainCourse:
        return Icons.dinner_dining;
      case MenuCategory.dessert:
        return Icons.cake;
      case MenuCategory.drink:
        return Icons.local_cafe;
      case MenuCategory.alcohol:
        return Icons.local_bar;
    }
  }

  Widget _buildAddButton() {
    final button = Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppDesign.primaryStart.withOpacity(0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.add, size: 20, color: AppDesign.primaryStart),
    );
    if (onQuickAdd == null) return button;
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onQuickAdd,
      child: button,
    );
  }

  Widget _buildStepper() {
    return Container(
      decoration: BoxDecoration(
        color: AppDesign.primaryStart,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(20),
            ),
            onTap: onQuickRemove,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Icon(Icons.remove, size: 16, color: Colors.white),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '$quantityInCart',
              style: AppDesign.bodyMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          InkWell(
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(20),
            ),
            onTap: onQuickAdd,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Icon(Icons.add, size: 16, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
