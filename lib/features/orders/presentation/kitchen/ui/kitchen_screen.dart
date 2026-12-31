import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/theme/app_design.dart';
import 'package:hotel_manager/core/localization/app_language_cubit.dart';
import 'package:hotel_manager/core/localization/app_strings.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/features/orders/logic/order_cubit.dart';
import '../widgets/kds_ticket.dart';
import '../widgets/kds_legend.dart';

class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key});

  static const String routeName = '/kitchen';

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  CourseType? _selectedCourse;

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

    return Scaffold(
      backgroundColor: AppDesign.neutral100,
      appBar: AppBar(
        title: Text(AppStrings.t(lang, 'kitchenTitle')),
        backgroundColor: Colors.white,
        elevation: 1,
        centerTitle: false,
        titleTextStyle: AppDesign.headlineSmall.copyWith(
          color: AppDesign.neutral900,
          fontWeight: FontWeight.bold,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline, color: AppDesign.neutral700),
            onPressed: () => _showKdsInfo(context),
          ),
          if (!isNarrow) const KdsLegend(),
        ],
      ),
      body: Column(
        children: [
          if (isNarrow)
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.only(bottom: 6),
              child: const SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: KdsLegend(),
              ),
            ),
          _buildCourseFilterBar(lang),
          Expanded(
            child: BlocBuilder<OrderCubit, OrderState>(
              builder: (context, state) {
                if (state is OrderLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is OrderLoaded) {
                  final activeOrders = state.orders
                      .where(
                        (o) =>
                            o.status != OrderStatus.cancelled &&
                            o.status != OrderStatus.served &&
                            (_selectedCourse == null ||
                                o.items.any((i) => i.course == _selectedCourse)),
                      )
                      .toList();

                  // Sort by priority (VIP/Rush first) then by oldest timestamp
                  activeOrders.sort((a, b) {
                    if (a.priority != b.priority) {
                      return b.priority.index.compareTo(a.priority.index);
                    }
                    return a.timestamp.compareTo(b.timestamp);
                  });

                  if (activeOrders.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.restaurant,
                            size: 64,
                            color: AppDesign.neutral300,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            AppStrings.t(lang, 'noActiveTickets'),
                            style: AppDesign.bodyLarge.copyWith(
                              color: AppDesign.neutral600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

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
                if (state is OrderError) {
                  return Center(child: Text('Error: ${state.message}'));
                }
                return const Center(child: CircularProgressIndicator());
              },
            ),
          ),
        ],
      ),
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
