import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/core/localization/app_language_cubit.dart';
import 'package:hotel_manager/core/localization/app_strings.dart';
import 'package:hotel_manager/core/models/inventory_models.dart';
import 'package:hotel_manager/core/models/user_model.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';
import 'package:hotel_manager/features/inventory/purchase_orders/presentation/purchase_orders_screen.dart';
import 'package:hotel_manager/features/inventory/stock/logic/inventory_cubit.dart';
import 'package:hotel_manager/features/inventory/stock/logic/inventory_state.dart';
import 'package:hotel_manager/features/inventory/stock/presentation/add_inventory_item_dialog.dart';
import 'package:hotel_manager/features/inventory/goods_receipt/presentation/goods_receiving_screen.dart';
import 'package:hotel_manager/features/inventory/stock/presentation/reorder_dialog.dart';
import 'package:hotel_manager/features/inventory/goods_receipt/presentation/grn_tracking_screen.dart';

import 'package:hotel_manager/component/buttons/icon_button_with_label.dart';
import 'package:hotel_manager/component/headers/section_header.dart';
import 'package:hotel_manager/component/badges/status_badge.dart';
import 'package:hotel_manager/component/states/empty_state.dart';
import 'package:hotel_manager/component/cards/premium_info_card.dart';
import 'package:hotel_manager/component/inputs/premium_search_bar.dart';
import 'package:hotel_manager/theme/app_design.dart';

/// Premium Inventory Management Screen
///
/// Features:
/// - Low stock alerts with reorder functionality
/// - Search and filter
/// - Premium card-based UI
/// - Interactive animations
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  static const String routeName = '/inventory';

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  String _searchQuery = '';
  ItemCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final lang = AppStrings.langOf(context);
    final authState = context.watch<AuthCubit>().state;
    final bool isReadOnly =
        authState is AuthVerified && authState.role == UserRole.housekeeping;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t(lang, 'inventoryTitle')),
        actions: [
          IconButtonWithLabel(
            icon: Icons.receipt_long,
            label: AppStrings.t(lang, 'orders'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PurchaseOrdersScreen(),
                ),
              );
            },
            isVertical: true,
            iconSize: 20,
            fontSize: 10,
          ),
          const SizedBox(width: AppDesign.space2),
          if (!isReadOnly) ...[
            IconButtonWithLabel(
              icon: Icons.inventory_2,
              label: AppStrings.t(lang, 'receive'),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const GoodsReceivingScreen(),
                  ),
                );
              },
              isVertical: true,
              iconSize: 20,
              fontSize: 10,
            ),
            const SizedBox(width: AppDesign.space2),
            IconButtonWithLabel(
              icon: Icons.add,
              label: AppStrings.t(lang, 'add'),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => const AddInventoryItemDialog(),
                );
              },
              isVertical: true,
              iconSize: 20,
              fontSize: 10,
            ),
            const SizedBox(width: AppDesign.space2),
          ],
          IconButtonWithLabel(
            icon: Icons.local_shipping,
            label: AppStrings.t(lang, 'grn'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const GRNTrackingScreen(),
                ),
              );
            },
            isVertical: true,
            iconSize: 20,
            fontSize: 10,
          ),
          const SizedBox(width: AppDesign.space2),
        ],
      ),
      body: BlocBuilder<InventoryCubit, InventoryState>(
        builder: (context, state) {
          if (state is InventoryError) {
            return EmptyState(
              icon: Icons.error_outline,
              title: 'Failed to Load Inventory',
              message: state.message,
              actionLabel: AppStrings.t(lang, 'retry'),
              onAction: () {
                final auth = context.read<AuthCubit>().state;
                if (auth is AuthVerified) {
                  context.read<InventoryCubit>().loadInventory(auth.hotelId);
                }
              },
            );
          }

          if (state is! InventoryLoaded) {
            return const Center(child: CircularProgressIndicator());
          }

          final items = state.items;
          final lowStockItems = items.where((i) => i.isLowStock).toList();

          // Apply search and filter
          var filteredItems = items.where((item) {
            final matchesSearch =
                _searchQuery.isEmpty ||
                item.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                item.category.name.toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                );
            final matchesCategory =
                _selectedCategory == null || item.category == _selectedCategory;
            return matchesSearch && matchesCategory;
          }).toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppDesign.space4,
              AppDesign.space4,
              AppDesign.space4,
              88,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// Search Bar
                PremiumSearchBar(
                  hintText: AppStrings.t(lang, 'searchInventory'),
                  onSearch: (query) {
                    setState(() {
                      _searchQuery = query;
                    });
                  },
                  showFilter: true,
                  onFilterTap: () => _showFilterDialog(context, lang),
                ),
                const SizedBox(height: AppDesign.space6),

                /// Low Stock Alerts
                if (lowStockItems.isNotEmpty) ...[
                  SectionHeader(
                    icon: Icons.warning,
                    title: AppStrings.t(lang, 'lowStockAlerts'),
                    subtitle: '${lowStockItems.length} items need reordering',
                    iconColor: AppDesign.error,
                    action: isReadOnly
                        ? null
                        : FilledButton.icon(
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (context) => ReorderDialog(
                                  preselectedItems: lowStockItems,
                                ),
                              );
                            },
                            icon: const Icon(Icons.shopping_cart, size: 18),
                            label: Text(AppStrings.t(lang, 'reorderAll')),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppDesign.error,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppDesign.space3,
                                vertical: AppDesign.space2,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: AppDesign.space4),
                  SizedBox(
                    height: 212,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: lowStockItems.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: AppDesign.space3),
                      itemBuilder: (context, index) {
                        return _buildLowStockCard(
                          context,
                          lowStockItems[index],
                          isReadOnly: isReadOnly,
                          lang: lang,
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppDesign.space8),
                ],

                /// All Items Section
                SectionHeader(
                  icon: Icons.inventory_2,
                  title: AppStrings.t(lang, 'allItems'),
                  subtitle: '${filteredItems.length} items',
                  action: _selectedCategory != null
                      ? TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _selectedCategory = null;
                            });
                          },
                          icon: const Icon(Icons.clear, size: 16),
                          label: Text(AppStrings.t(lang, 'clearFilters')),
                        )
                      : null,
                ),
                const SizedBox(height: AppDesign.space4),

                if (filteredItems.isEmpty)
                  EmptyState(
                    icon: Icons.search_off,
                    title: AppStrings.t(lang, 'noItemsFound'),
                    message: AppStrings.t(lang, 'adjustSearchOrFilters'),
                    actionLabel: AppStrings.t(lang, 'clearFilters'),
                    onAction: () {
                      setState(() {
                        _searchQuery = '';
                        _selectedCategory = null;
                      });
                    },
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredItems.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: AppDesign.space3),
                    itemBuilder: (context, index) {
                      return _buildItemCard(context, filteredItems[index]);
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLowStockCard(
    BuildContext context,
    InventoryItem item, {
    required bool isReadOnly,
    required AppLanguage lang,
  }) {
    return PremiumInfoCard(
      onTap: isReadOnly
          ? null
          : () {
              showDialog(
                context: context,
                builder: (context) => ReorderDialog(preselectedItems: [item]),
              );
            },
      child: SizedBox(
        width: 200,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.name,
                    style: AppDesign.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(Icons.warning, color: AppDesign.error, size: 20),
              ],
            ),
            const SizedBox(height: AppDesign.space2),
            Text(
              item.category.name.toUpperCase(),
              style: AppDesign.labelSmall.copyWith(color: AppDesign.neutral500),
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  item.quantity.toStringAsFixed(0),
                  style: AppDesign.headlineMedium.copyWith(
                    color: AppDesign.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: AppDesign.space1),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    item.unit.name,
                    style: AppDesign.bodySmall.copyWith(color: AppDesign.error),
                  ),
                ),
              ],
            ),
            Text(
              'Min: ${item.minQuantity.toStringAsFixed(0)}',
              style: AppDesign.labelSmall.copyWith(color: AppDesign.neutral500),
            ),
            if (!isReadOnly) ...[
              const SizedBox(height: AppDesign.space2),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (context) =>
                          ReorderDialog(preselectedItems: [item]),
                    );
                  },
                  icon: const Icon(Icons.shopping_cart, size: 16),
                  label: Text(AppStrings.t(lang, 'reorder')),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppDesign.error,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDesign.space3,
                      vertical: AppDesign.space2,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildItemCard(BuildContext context, InventoryItem item) {
    return PremiumInfoCard(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppDesign.space3),
            decoration: BoxDecoration(
              color: item.isLowStock
                  ? AppDesign.error.withOpacity(0.1)
                  : AppDesign.neutral100,
              borderRadius: BorderRadius.circular(AppDesign.radiusMd),
            ),
            child: Icon(
              _getCategoryIcon(item.category),
              color: item.isLowStock ? AppDesign.error : AppDesign.neutral600,
              size: 24,
            ),
          ),
          const SizedBox(width: AppDesign.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: AppDesign.titleMedium),
                const SizedBox(height: 2),
                Text(
                  '${item.category.name.toUpperCase()} • ₹${item.pricePerUnit}/${item.unit.name}',
                  style: AppDesign.bodySmall.copyWith(
                    color: AppDesign.neutral500,
                  ),
                ),
              ],
            ),
          ),
          if (item.isLowStock)
            StatusBadge.error(label: 'Low Stock', showGlow: false),
          const SizedBox(width: AppDesign.space3),
          Text(
            '${item.quantity.toStringAsFixed(0)} ${item.unit.name}',
            style: AppDesign.titleSmall.copyWith(
              color: item.isLowStock ? AppDesign.error : AppDesign.neutral900,
            ),
          ),
        ],
      ),
    );
  }

  IconData _getCategoryIcon(ItemCategory category) {
    switch (category) {
      case ItemCategory.food:
        return Icons.restaurant;
      case ItemCategory.beverage:
        return Icons.local_bar;
      case ItemCategory.housekeeping:
        return Icons.cleaning_services;
      case ItemCategory.maintenance:
        return Icons.build;
      case ItemCategory.other:
        return Icons.spa;
    }
  }

  void _showFilterDialog(BuildContext context, AppLanguage lang) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(AppDesign.space4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Filter by Category', style: AppDesign.titleLarge),
            const SizedBox(height: AppDesign.space4),
            Wrap(
              spacing: AppDesign.space2,
              runSpacing: AppDesign.space2,
              children: [
                FilterChip(
                  label: Text(AppStrings.t(lang, 'all')),
                  selected: _selectedCategory == null,
                  onSelected: (selected) {
                    setState(() {
                      _selectedCategory = null;
                    });
                    Navigator.pop(context);
                  },
                ),
                ...ItemCategory.values.map((category) {
                  return FilterChip(
                    label: Text(category.name.toUpperCase()),
                    selected: _selectedCategory == category,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = selected ? category : null;
                      });
                      Navigator.pop(context);
                    },
                  );
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
