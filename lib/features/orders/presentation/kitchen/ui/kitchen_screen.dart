import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/theme/app_design.dart';
import 'package:hotel_manager/core/localization/app_language_cubit.dart';
import 'package:hotel_manager/core/localization/app_strings.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/features/orders/logic/order_cubit.dart';
import '../widgets/kds_batch_recommendations.dart';
import '../widgets/kds_legend.dart';
import '../widgets/kds_summary_strip.dart';
import '../widgets/kds_ticket.dart';

class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key});

  static const String routeName = '/kitchen';

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  CourseType? _selectedCourse;
  KdsStatus? _selectedStatus;

  static const _courseFilters = <(CourseType?, String)>[
    (null, 'all'),
    (CourseType.starters, 'starters'),
    (CourseType.mains, 'mains'),
    (CourseType.drinks, 'drinks'),
    (CourseType.desserts, 'desserts'),
  ];

  @override
  Widget build(BuildContext context) {
    final lang = AppStrings.langOf(context);
    final isNarrow = MediaQuery.sizeOf(context).width < 700;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: AppDesign.neutral100,
      appBar: AppBar(
        title: Text(AppStrings.t(lang, 'kitchenTitle')),
        backgroundColor: scheme.surface,
        elevation: 1,
        centerTitle: false,
        titleTextStyle: AppDesign.headlineSmall.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.bold,
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.info_outline, color: scheme.onSurfaceVariant),
            onPressed: () => _showKdsInfo(context),
          ),
          if (!isNarrow) const KdsLegend(),
        ],
      ),
      body: BlocBuilder<OrderCubit, OrderState>(
        builder: (context, state) {
          if (state is OrderError) {
            return Center(child: Text('Error: ${state.message}'));
          }
          if (state is! OrderLoaded) {
            return const Center(child: CircularProgressIndicator());
          }

          final baseActiveOrders = state.orders
              .where(
                (o) =>
                    o.status != OrderStatus.cancelled &&
                    o.status != OrderStatus.served,
              )
              .toList()
            ..sort((a, b) {
              if (a.priority != b.priority) {
                return b.priority.index.compareTo(a.priority.index);
              }
              return a.timestamp.compareTo(b.timestamp);
            });

          final filteredOrders = baseActiveOrders
              .where(
                (o) =>
                    (_selectedCourse == null ||
                        o.items.any((i) => i.course == _selectedCourse)) &&
                    (_selectedStatus == null ||
                        KdsSummaryStrip.matchesFilter(o, _selectedStatus!)),
              )
              .toList();

          return Column(
            children: [
              if (isNarrow)
                Container(
                  width: double.infinity,
                  color: scheme.surface,
                  padding: const EdgeInsets.only(bottom: 6),
                  child: const SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: KdsLegend(),
                  ),
                ),
              KdsSummaryStrip(
                orders: baseActiveOrders,
                selectedStatus: _selectedStatus,
                onStatusChanged: (status) =>
                    setState(() => _selectedStatus = status),
              ),
              KdsBatchRecommendations(orders: baseActiveOrders),
              _buildCourseFilterBar(lang),
              Expanded(
                child: filteredOrders.isEmpty
                    ? _buildEmptyState(lang)
                    : _buildTicketGrid(filteredOrders),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(AppLanguage lang) {
    final hasFilter = _selectedCourse != null || _selectedStatus != null;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.restaurant, size: 64, color: AppDesign.neutral300),
          const SizedBox(height: 16),
          Text(
            AppStrings.t(lang, 'noActiveTickets'),
            style: AppDesign.bodyLarge.copyWith(color: AppDesign.neutral600),
          ),
          if (hasFilter) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => setState(() {
                _selectedCourse = null;
                _selectedStatus = null;
              }),
              icon: const Icon(Icons.filter_alt_off_outlined),
              label: const Text('Clear filters'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTicketGrid(List<Order> activeOrders) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 700) {
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: activeOrders.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final order = activeOrders[index];
              return SizedBox(
                height: _estimateTicketHeight(order),
                child: KdsTicket(order: order),
              );
            },
          );
        }

        final crossAxisCount = constraints.maxWidth > 1200 ? 3 : 2;
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            mainAxisExtent: 360,
          ),
          itemCount: activeOrders.length,
          itemBuilder: (context, index) {
            return KdsTicket(order: activeOrders[index]);
          },
        );
      },
    );
  }

  /// Estimates a tight height for [KdsTicket] on mobile so 1-item tickets
  /// do not leave huge blank space while preserving its internal scroll view.
  double _estimateTicketHeight(Order order) {
    const double headerHeight = 96;
    const double bodyPadding = 24;
    const double dividerHeight = 16;
    double itemsHeight = 0;

    for (int i = 0; i < order.items.length; i++) {
      final item = order.items[i];
      double rowHeight = 58;
      if (item.notes != null && item.notes!.isNotEmpty) {
        rowHeight += 22;
      }
      if (item.kdsStatus == KdsStatus.fired ||
          item.kdsStatus == KdsStatus.preparing) {
        rowHeight += 16;
      }
      itemsHeight += rowHeight + (i > 0 ? dividerHeight : 0);
    }

    final double notesHeight =
        (order.orderNotes != null && order.orderNotes!.isNotEmpty) ? 46 : 0;

    return headerHeight + bodyPadding + itemsHeight + notesHeight;
  }

  Widget _buildCourseFilterBar(AppLanguage lang) {
    return Container(
      height: 52,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _courseFilters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (course, key) = _courseFilters[index];
          final isSelected = _selectedCourse == course;
          return Center(
            child: FilterChip(
              label: Text(AppStrings.t(lang, key)),
              selected: isSelected,
              onSelected: (_) => setState(() => _selectedCourse = course),
            ),
          );
        },
      ),
    );
  }

  void _showKdsInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('KDS System Info'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text('• FIRE: Start cooking items in a course.'),
            Text('• PREP: Item is being prepared by the chef.'),
            Text('• READY: Item is cooked and waiting to be served.'),
            Text('• SERVE: Item has been delivered to the customer.'),
            SizedBox(height: 12),
            Text('Orders are sorted by Priority (VIP first) then by Time.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}
