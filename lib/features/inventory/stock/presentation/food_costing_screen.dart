import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/component/badges/status_badge.dart';
import 'package:hotel_manager/component/cards/premium_info_card.dart';
import 'package:hotel_manager/component/inputs/premium_search_bar.dart';
import 'package:hotel_manager/component/states/empty_state.dart';
import 'package:hotel_manager/core/localization/app_language_cubit.dart';
import 'package:hotel_manager/core/localization/app_strings.dart';
import 'package:hotel_manager/core/models/inventory_models.dart';
import 'package:hotel_manager/core/models/ordering_models.dart';
import 'package:hotel_manager/core/models/restaurant_models.dart';
import 'package:hotel_manager/core/services/database_service.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';
import 'package:hotel_manager/features/inventory/stock/logic/inventory_cubit.dart';
import 'package:hotel_manager/features/inventory/stock/logic/inventory_state.dart';
import 'package:hotel_manager/features/orders/logic/order_cubit.dart';
import 'package:hotel_manager/features/settings/data/repositories/settings_repository.dart';
import 'package:hotel_manager/features/settings/presentation/menu/menu_form_screen.dart';
import 'package:hotel_manager/theme/app_design.dart';

/// Menu Engineering matrix classification for a dish.
enum MenuMatrixClass { star, plowhorse, puzzle, dog }

extension _MenuMatrixClassX on MenuMatrixClass {
  String get label => switch (this) {
    MenuMatrixClass.star => 'Star',
    MenuMatrixClass.plowhorse => 'Plowhorse',
    MenuMatrixClass.puzzle => 'Puzzle',
    MenuMatrixClass.dog => 'Dog',
  };

  Color get color => switch (this) {
    MenuMatrixClass.star => AppDesign.success,
    MenuMatrixClass.plowhorse => AppDesign.warning,
    MenuMatrixClass.puzzle => AppDesign.primaryStart,
    MenuMatrixClass.dog => AppDesign.error,
  };

  IconData get icon => switch (this) {
    MenuMatrixClass.star => Icons.star_rounded,
    MenuMatrixClass.plowhorse => Icons.trending_up_rounded,
    MenuMatrixClass.puzzle => Icons.extension_rounded,
    MenuMatrixClass.dog => Icons.trending_down_rounded,
  };

  StatusType get statusType => switch (this) {
    MenuMatrixClass.star => StatusType.success,
    MenuMatrixClass.plowhorse => StatusType.warning,
    MenuMatrixClass.puzzle => StatusType.info,
    MenuMatrixClass.dog => StatusType.error,
  };
}

/// Computed costing and profitability metrics for a single [MenuItem].
class _DishCostMetrics {
  const _DishCostMetrics({
    required this.item,
    required this.ingredientCost,
    required this.sellingPrice,
    required this.grossProfit,
    required this.foodCostPercent,
    required this.unitsSold,
    required this.hasRecipe,
    required this.matrixClass,
  });

  final MenuItem item;
  final double ingredientCost;
  final double sellingPrice;
  final double grossProfit;
  final double foodCostPercent;
  final int unitsSold;
  final bool hasRecipe;
  final MenuMatrixClass matrixClass;
}

/// Live Food Costing & Menu Engineering Matrix screen.
///
/// Combines [DatabaseService.streamMenuItems], [InventoryCubit], and
/// [OrderCubit] to compute recipe ingredient cost, gross profit, food cost %,
/// units sold, and Star/Plowhorse/Puzzle/Dog classification per dish.
class FoodCostingScreen extends StatefulWidget {
  const FoodCostingScreen({super.key, this.databaseService});

  static const String routeName = '/food-costing';

  /// Optional override for testing or custom DI.
  final DatabaseService? databaseService;

  @override
  State<FoodCostingScreen> createState() => _FoodCostingScreenState();
}

class _FoodCostingScreenState extends State<FoodCostingScreen> {
  static const double _highCostThreshold = 35.0;
  static const double _warnCostThreshold = 30.0;

  MenuMatrixClass? _selectedFilter;
  String _searchQuery = '';
  late final DatabaseService _db;
  Stream<List<MenuItem>>? _menuStream;
  String? _activeHotelId;

  @override
  void initState() {
    super.initState();
    _db = widget.databaseService ?? DatabaseService();
  }

  Stream<List<MenuItem>> _streamFor(String hotelId) {
    if (_menuStream == null || _activeHotelId != hotelId) {
      _activeHotelId = hotelId;
      _menuStream = _db.streamMenuItems(hotelId);
    }
    return _menuStream!;
  }

  String? _readHotelId(BuildContext context) {
    try {
      final authState = context.watch<AuthCubit>().state;
      if (authState is AuthVerified) return authState.hotelId;
    } catch (_) {
      return null;
    }
    return null;
  }

  List<InventoryItem> _readInventoryItems(BuildContext context) {
    try {
      final state = context.watch<InventoryCubit>().state;
      if (state is InventoryLoaded) return state.items;
    } catch (_) {
      // Fallback when InventoryCubit is absent or not yet loaded.
    }
    return const [];
  }

  List<Order> _readOrders(BuildContext context) {
    try {
      final state = context.watch<OrderCubit>().state;
      if (state is OrderLoaded) return state.orders;
    } catch (_) {
      // Fallback when OrderCubit is absent or not yet loaded.
    }
    return const [];
  }

  static double _median(List<double> values) {
    if (values.isEmpty) return 0;
    final sorted = [...values]..sort();
    final mid = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) / 2;
  }

  List<_DishCostMetrics> _computeMetrics({
    required List<MenuItem> menuItems,
    required List<InventoryItem> inventoryItems,
    required List<Order> orders,
  }) {
    final invById = {for (final inv in inventoryItems) inv.id: inv};

    final unitsByMenuId = <String, int>{};
    for (final order in orders) {
      if (order.status == OrderStatus.cancelled) continue;
      for (final orderItem in order.items) {
        if (orderItem.kdsStatus == KdsStatus.cancelled) continue;
        unitsByMenuId.update(
          orderItem.menuItemId,
          (v) => v + orderItem.quantity,
          ifAbsent: () => orderItem.quantity,
        );
      }
    }

    final drafts = menuItems.map((item) {
      final recipe = item.recipe ?? const [];
      double ingredientCost = 0;
      for (final ing in recipe) {
        final inv = invById[ing.inventoryItemId];
        if (inv != null) {
          ingredientCost += ing.quantity * inv.pricePerUnit;
        }
      }
      final sellingPrice = item.price;
      final grossProfit = sellingPrice - ingredientCost;
      final foodCostPercent =
          sellingPrice > 0 ? (ingredientCost / sellingPrice) * 100 : 0.0;
      return (
        item: item,
        ingredientCost: ingredientCost,
        sellingPrice: sellingPrice,
        grossProfit: grossProfit,
        foodCostPercent: foodCostPercent,
        unitsSold: unitsByMenuId[item.id] ?? 0,
        hasRecipe: recipe.isNotEmpty,
      );
    }).toList();

    final medianProfit = _median(drafts.map((d) => d.grossProfit).toList());
    final medianUnits =
        _median(drafts.map((d) => d.unitsSold.toDouble()).toList());

    final metrics = drafts.map((d) {
      final highProfit = d.grossProfit >= medianProfit;
      final highPop = d.unitsSold >= medianUnits;
      final MenuMatrixClass matrixClass;
      if (highPop && highProfit) {
        matrixClass = MenuMatrixClass.star;
      } else if (highPop && !highProfit) {
        matrixClass = MenuMatrixClass.plowhorse;
      } else if (!highPop && highProfit) {
        matrixClass = MenuMatrixClass.puzzle;
      } else {
        matrixClass = MenuMatrixClass.dog;
      }
      return _DishCostMetrics(
        item: d.item,
        ingredientCost: d.ingredientCost,
        sellingPrice: d.sellingPrice,
        grossProfit: d.grossProfit,
        foodCostPercent: d.foodCostPercent,
        unitsSold: d.unitsSold,
        hasRecipe: d.hasRecipe,
        matrixClass: matrixClass,
      );
    }).toList();

    metrics.sort((a, b) => b.foodCostPercent.compareTo(a.foodCostPercent));
    return metrics;
  }

  void _openEditMenuItem(BuildContext context, MenuItem item) {
    SettingsRepository? settingsRepo;
    try {
      settingsRepo = context.read<SettingsRepository>();
    } catch (_) {
      settingsRepo = null;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MenuFormScreen(
          hotelId: item.hotelId,
          existingItem: item,
          onSave: (updated) async {
            if (settingsRepo != null) {
              await settingsRepo.saveMenuItem(updated);
            } else {
              await _db.saveMenuItem(updated);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hotelId = _readHotelId(context);
    final inventoryItems = _readInventoryItems(context);
    final orders = _readOrders(context);

    final lang = AppStrings.langOf(context);
    final title = switch (lang) {
      AppLanguage.hi => 'फूड कॉस्टिंग और मेनू मैट्रिक्स',
      AppLanguage.pa => 'ਫੂਡ ਕਾਸਟਿੰਗ ਅਤੇ ਮੀਨੂ ਮੈਟ੍ਰਿਕਸ',
      AppLanguage.en => 'Food Costing & Menu Matrix',
    };

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: hotelId == null
            ? const EmptyState(
                icon: Icons.lock_outline,
                title: 'Sign in required',
                message: 'Please sign in to view food costing analytics.',
              )
            : StreamBuilder<List<MenuItem>>(
                stream: _streamFor(hotelId),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return EmptyState(
                      icon: Icons.error_outline,
                      title: 'Failed to load menu',
                      message: snapshot.error.toString(),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final menuItems = snapshot.data!;
                  if (menuItems.isEmpty) {
                    return const EmptyState(
                      icon: Icons.restaurant_menu_outlined,
                      title: 'No menu items yet',
                      message: 'Add menu items with recipes to track costs.',
                    );
                  }
                  final metrics = _computeMetrics(
                    menuItems: menuItems,
                    inventoryItems: inventoryItems,
                    orders: orders,
                  );
                  return _buildContent(context, metrics);
                },
              ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, List<_DishCostMetrics> all) {
    final lang = AppStrings.langOf(context);
    final searchHint = switch (lang) {
      AppLanguage.hi => 'डिश या श्रेणी खोजें...',
      AppLanguage.pa => 'ਡਿਸ਼ ਜਾਂ ਸ਼੍ਰੇਣੀ ਖੋਜੋ...',
      AppLanguage.en => 'Search dish or category...',
    };
    final query = _searchQuery.trim().toLowerCase();
    final filtered = all.where((m) {
      final matchesFilter =
          _selectedFilter == null || m.matrixClass == _selectedFilter;
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return m.item.name.toLowerCase().contains(query) ||
          m.item.category.displayName.toLowerCase().contains(query);
    }).toList();

    final withRecipe = all.where((m) => m.hasRecipe && m.sellingPrice > 0);
    final avgFoodCost = withRecipe.isEmpty
        ? 0.0
        : withRecipe.fold<double>(0, (s, m) => s + m.foodCostPercent) /
              withRecipe.length;
    final starCount =
        all.where((m) => m.matrixClass == MenuMatrixClass.star).length;
    final highCostCount =
        all.where((m) => m.foodCostPercent > _highCostThreshold).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppDesign.space4,
        AppDesign.space4,
        AppDesign.space4,
        88,
      ),
      children: [
        PremiumSearchBar(
          hintText: searchHint,
          debounce: const Duration(milliseconds: 200),
          onSearch: (q) => setState(() => _searchQuery = q),
        ),
        const SizedBox(height: AppDesign.space3),
        _KpiSummaryRow(
          avgFoodCost: avgFoodCost,
          starCount: starCount,
          highCostCount: highCostCount,
          highCostThreshold: _highCostThreshold,
        ),
        const SizedBox(height: AppDesign.space4),
        _MatrixFilterBar(
          all: all,
          selected: _selectedFilter,
          onSelected: (value) => setState(() => _selectedFilter = value),
        ),
        const SizedBox(height: AppDesign.space4),
        if (filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppDesign.space8),
            child: EmptyState(
              icon: query.isNotEmpty
                  ? Icons.search_off_rounded
                  : Icons.filter_alt_off_outlined,
              title: query.isNotEmpty
                  ? 'No matching dishes'
                  : 'No dishes in this quadrant',
              message: query.isNotEmpty
                  ? 'Try adjusting your search or filter.'
                  : 'Try selecting another menu engineering filter.',
            ),
          )
        else
          for (final dish in filtered) ...[
            _DishCostCard(
              metrics: dish,
              warnThreshold: _warnCostThreshold,
              highThreshold: _highCostThreshold,
              onEdit: () => _openEditMenuItem(context, dish.item),
            ),
            const SizedBox(height: AppDesign.space3),
          ],
      ],
    );
  }
}

class _KpiSummaryRow extends StatelessWidget {
  const _KpiSummaryRow({
    required this.avgFoodCost,
    required this.starCount,
    required this.highCostCount,
    required this.highCostThreshold,
  });

  final double avgFoodCost;
  final int starCount;
  final int highCostCount;
  final double highCostThreshold;

  @override
  Widget build(BuildContext context) {
    final avgColor = avgFoodCost > highCostThreshold
        ? AppDesign.error
        : avgFoodCost > 30
        ? AppDesign.warning
        : AppDesign.success;

    return Row(
      children: [
        Expanded(
          child: StatCard(
            label: 'Avg Food Cost %',
            value: '${avgFoodCost.toStringAsFixed(1)}%',
            icon: Icons.pie_chart_outline_rounded,
            color: avgColor,
          ),
        ),
        const SizedBox(width: AppDesign.space3),
        Expanded(
          child: StatCard(
            label: 'Stars',
            value: '$starCount',
            icon: Icons.star_rounded,
            color: AppDesign.success,
          ),
        ),
        const SizedBox(width: AppDesign.space3),
        Expanded(
          child: StatCard(
            label: 'High-Cost >${highCostThreshold.toInt()}%',
            value: '$highCostCount',
            icon: Icons.warning_amber_rounded,
            color: highCostCount > 0 ? AppDesign.error : AppDesign.neutral500,
          ),
        ),
      ],
    );
  }
}

class _MatrixFilterBar extends StatelessWidget {
  const _MatrixFilterBar({
    required this.all,
    required this.selected,
    required this.onSelected,
  });

  final List<_DishCostMetrics> all;
  final MenuMatrixClass? selected;
  final ValueChanged<MenuMatrixClass?> onSelected;

  @override
  Widget build(BuildContext context) {
    int countFor(MenuMatrixClass c) =>
        all.where((m) => m.matrixClass == c).length;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          FilterChip(
            label: Text('All (${all.length})'),
            selected: selected == null,
            onSelected: (_) => onSelected(null),
          ),
          const SizedBox(width: AppDesign.space2),
          for (final mc in MenuMatrixClass.values) ...[
            FilterChip(
              avatar: Icon(mc.icon, size: 16, color: mc.color),
              label: Text('${mc.label} (${countFor(mc)})'),
              selected: selected == mc,
              selectedColor: mc.color.withValues(alpha: 0.16),
              checkmarkColor: mc.color,
              onSelected: (_) => onSelected(mc),
            ),
            const SizedBox(width: AppDesign.space2),
          ],
        ],
      ),
    );
  }
}

class _DishCostCard extends StatelessWidget {
  const _DishCostCard({
    required this.metrics,
    required this.warnThreshold,
    required this.highThreshold,
    required this.onEdit,
  });

  final _DishCostMetrics metrics;
  final double warnThreshold;
  final double highThreshold;
  final VoidCallback onEdit;

  Color get _costColor {
    if (metrics.foodCostPercent > highThreshold) return AppDesign.error;
    if (metrics.foodCostPercent > warnThreshold) return AppDesign.warning;
    return AppDesign.success;
  }

  @override
  Widget build(BuildContext context) {
    final marginRatio = metrics.sellingPrice > 0
        ? (metrics.grossProfit / metrics.sellingPrice).clamp(0.0, 1.0)
        : 0.0;
    final mc = metrics.matrixClass;

    return PremiumInfoCard(
      enableHover: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      metrics.item.name,
                      style: AppDesign.titleMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${metrics.item.category.displayName} • ${metrics.unitsSold} sold',
                      style: AppDesign.bodySmall.copyWith(
                        color: AppDesign.neutral500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppDesign.space2),
              StatusBadge(
                label: mc.label,
                type: mc.statusType,
                icon: mc.icon,
                showGlow: false,
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18),
                tooltip: 'Edit Menu Item',
                visualDensity: VisualDensity.compact,
                onPressed: onEdit,
              ),
            ],
          ),
          if (!metrics.hasRecipe) ...[
            const SizedBox(height: AppDesign.space2),
            const StatusBadge.warning(
              label: 'No recipe linked',
              icon: Icons.warning_amber_rounded,
              showGlow: false,
            ),
          ],
          const SizedBox(height: AppDesign.space3),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MetricCell(
                label: 'Cost',
                value: '₹${metrics.ingredientCost.toStringAsFixed(0)}',
              ),
              _MetricCell(
                label: 'Price',
                value: '₹${metrics.sellingPrice.toStringAsFixed(0)}',
              ),
              _MetricCell(
                label: 'Profit',
                value: '₹${metrics.grossProfit.toStringAsFixed(0)}',
                valueColor: metrics.grossProfit >= 0
                    ? AppDesign.success
                    : AppDesign.error,
              ),
              _MetricCell(
                label: 'Food Cost',
                value: '${metrics.foodCostPercent.toStringAsFixed(1)}%',
                valueColor: _costColor,
                alignEnd: true,
              ),
            ],
          ),
          const SizedBox(height: AppDesign.space3),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDesign.radiusFull),
            child: LinearProgressIndicator(
              value: marginRatio,
              minHeight: 6,
              backgroundColor: AppDesign.neutral200,
              valueColor: AlwaysStoppedAnimation<Color>(_costColor),
            ),
          ),
          const SizedBox(height: AppDesign.space1),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Gross Margin ${(marginRatio * 100).toStringAsFixed(0)}%',
                style: AppDesign.labelSmall.copyWith(
                  color: AppDesign.neutral500,
                ),
              ),
              Text(
                metrics.foodCostPercent > highThreshold
                    ? 'Above ${highThreshold.toInt()}% target'
                    : 'Healthy margin',
                style: AppDesign.labelSmall.copyWith(color: _costColor),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({
    required this.label,
    required this.value,
    this.valueColor,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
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
            color: valueColor ?? AppDesign.neutral900,
          ),
        ),
      ],
    );
  }
}
