import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';
import 'package:hotel_manager/features/billing/ui/billing_screen.dart';
import 'package:hotel_manager/features/orders/presentation/order_history/ui/order_history_screen.dart';
import 'package:hotel_manager/features/orders/presentation/order_taking/ui/order_taking_screen.dart';
import '../../../core/localization/app_language_cubit.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/models/models.dart';
import '../../../theme/app_design.dart';
import '../../../theme/status_colors.dart';
import '../logic/table_cubit.dart';
import '../logic/table_state.dart';
import '../../orders/logic/order_cubit.dart';
import '../../../component/buttons/premium_button.dart';
import '../../../component/feedback/custom_snackbar.dart';
import '../../checklists/ui/checklist_list_screen.dart';

class TableDashboardScreen extends StatelessWidget {
  const TableDashboardScreen({super.key});

  static const String routeName = '/tables';

  @override
  Widget build(BuildContext context) {
    final lang = AppStrings.langOf(context);
    return Scaffold(
      backgroundColor: AppDesign.neutral50,
      appBar: AppBar(
        title: Text(AppStrings.t(lang, 'tablesTitle')),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppDesign.headlineSmall.copyWith(
          color: AppDesign.neutral900,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: const IconThemeData(color: AppDesign.neutral900),
        actions: [
          IconButton(
            icon: const Icon(Icons.event_seat_outlined, color: AppDesign.primaryStart),
            onPressed: () => context.go('/reservations'),
            tooltip: 'Reservations',
          ),
          IconButton(
            icon: const Icon(Icons.info_outline, color: AppDesign.primaryStart),
            onPressed: () => _showTablesGuide(context, lang),
            tooltip: 'Floor Plan Guide',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: BlocBuilder<TableCubit, TableState>(
          builder: (context, tableState) {
            if (tableState is TableLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (tableState is TableError) {
              return Center(child: Text(tableState.message));
            }
            if (tableState is TableLoaded) {
              return BlocBuilder<OrderCubit, OrderState>(
                builder: (context, orderState) {
                  final orders = orderState is OrderLoaded
                      ? orderState.orders
                      : <Order>[];

                  return _TableDashboardContent(
                    tables: tableState.tables,
                    orders: orders,
                  );
                },
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  void _showTablesGuide(BuildContext context, AppLanguage lang) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Floor Plan Guide'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Table Statuses:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _StatusGuideItem(
              color: Colors.green,
              label: AppStrings.t(lang, 'available'),
              desc: 'Ready for seating.',
            ),
            _StatusGuideItem(
              color: Colors.orange.shade700,
              label: AppStrings.t(lang, 'occupied'),
              desc: 'Guests seated, ordering active.',
            ),
            _StatusGuideItem(
              color: Colors.deepPurple,
              label: AppStrings.t(lang, 'billed'),
              desc: 'Bill generated, payment pending.',
            ),
            _StatusGuideItem(
              color: Colors.blueGrey,
              label: AppStrings.t(lang, 'cleaning'),
              desc: 'Tables being prepared.',
            ),
            _StatusGuideItem(
              color: Colors.indigo,
              label: AppStrings.t(lang, 'reserved'),
              desc: 'Held for upcoming guests.',
            ),
            SizedBox(height: 16),
            Text('Quick Tips:', style: TextStyle(fontWeight: FontWeight.bold)),
            Text(
              '• Tap any table for quick actions (Take Order, Reserve Table, Bill).',
              style: TextStyle(height: 1.5),
            ),
            Text(
              '• Long Press (Managers) for table status overrides.',
              style: TextStyle(height: 1.5),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.t(lang, 'close')),
          ),
        ],
      ),
    );
  }
}

class _StatusGuideItem extends StatelessWidget {
  final Color color;
  final String label;
  final String desc;

  const _StatusGuideItem({
    required this.color,
    required this.label,
    required this.desc,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          Text(desc, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

class _TableDashboardContent extends StatefulWidget {
  final List<TableEntity> tables;
  final List<Order> orders;

  const _TableDashboardContent({required this.tables, required this.orders});

  @override
  State<_TableDashboardContent> createState() => _TableDashboardContentState();
}

class _TableDashboardContentState extends State<_TableDashboardContent> {
  TableStatus? _selectedFilter;

  @override
  Widget build(BuildContext context) {
    final lang = AppStrings.langOf(context);
    final filteredTables = _selectedFilter == null
        ? widget.tables
        : widget.tables.where((t) => t.status == _selectedFilter).toList();

    return Column(
      children: [
        _buildFilterRow(lang),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth > 1200
                  ? 6
                  : (constraints.maxWidth > 800 ? 4 : 2);

              if (filteredTables.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.table_restaurant_outlined,
                        size: 64,
                        color: AppDesign.neutral300,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No tables found for this filter',
                        style: AppDesign.titleMedium.copyWith(
                          color: AppDesign.neutral500,
                        ),
                      ),
                    ],
                  ),
                );
              }

              final isMobile = constraints.maxWidth <= 800;
              return GridView.builder(
                padding: EdgeInsets.all(isMobile ? 12 : 16),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: isMobile ? 12 : 16,
                  mainAxisSpacing: isMobile ? 12 : 16,
                  childAspectRatio: isMobile ? 1.05 : 1.1,
                ),
                itemCount: filteredTables.length,
                itemBuilder: (context, index) {
                  final table = filteredTables[index];
                  final tableOrders = widget.orders
                      .where(
                        (o) =>
                            o.tableId == table.id &&
                            o.paymentStatus != PaymentStatus.paid &&
                            o.status != OrderStatus.cancelled,
                      )
                      .toList();
                  final activeOrder = tableOrders.isNotEmpty
                      ? tableOrders.first
                      : null;
                  final totalAmount = tableOrders.fold<double>(
                    0,
                    (sum, o) => sum + o.totalPrice,
                  );

                  return _TableTile(
                    table: table,
                    tableOrders: tableOrders,
                    activeOrder: activeOrder,
                    totalAmount: totalAmount,
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFilterRow(AppLanguage lang) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: AppDesign.neutral200),
        ),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          _FilterChip(
            label: AppStrings.t(lang, 'all'),
            count: widget.tables.length,
            isSelected: _selectedFilter == null,
            onSelected: () => setState(() => _selectedFilter = null),
            color: AppDesign.neutral700,
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: AppStrings.t(lang, 'available'),
            count: widget.tables
                .where((t) => t.status == TableStatus.available)
                .length,
            isSelected: _selectedFilter == TableStatus.available,
            onSelected: () =>
                setState(() => _selectedFilter = TableStatus.available),
            color: tableStatusColor(TableStatus.available),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: AppStrings.t(lang, 'occupied'),
            count: widget.tables
                .where((t) => t.status == TableStatus.occupied)
                .length,
            isSelected: _selectedFilter == TableStatus.occupied,
            onSelected: () =>
                setState(() => _selectedFilter = TableStatus.occupied),
            color: tableStatusColor(TableStatus.occupied),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: AppStrings.t(lang, 'billed'),
            count: widget.tables
                .where((t) => t.status == TableStatus.billed)
                .length,
            isSelected: _selectedFilter == TableStatus.billed,
            onSelected: () =>
                setState(() => _selectedFilter = TableStatus.billed),
            color: tableStatusColor(TableStatus.billed),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: AppStrings.t(lang, 'cleaning'),
            count: widget.tables
                .where((t) => t.status == TableStatus.cleaning)
                .length,
            isSelected: _selectedFilter == TableStatus.cleaning,
            onSelected: () =>
                setState(() => _selectedFilter = TableStatus.cleaning),
            color: tableStatusColor(TableStatus.cleaning),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: AppStrings.t(lang, 'reserved'),
            count: widget.tables
                .where((t) => t.status == TableStatus.reserved)
                .length,
            isSelected: _selectedFilter == TableStatus.reserved,
            onSelected: () =>
                setState(() => _selectedFilter = TableStatus.reserved),
            color: tableStatusColor(TableStatus.reserved),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onSelected;
  final Color color;

  const _FilterChip({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onSelected,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onSelected,
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: isSelected ? color : color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? color : color.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppDesign.bodySmall.copyWith(
                    color: isSelected ? Colors.white : color,
                    fontWeight: FontWeight.w600,
                    height: 1.0,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.25)
                        : color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    count.toString(),
                    style: AppDesign.bodySmall.copyWith(
                      color: isSelected ? Colors.white : color,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                      height: 1.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TableTile extends StatelessWidget {
  final TableEntity table;
  final List<Order> tableOrders;
  final Order? activeOrder;
  final double totalAmount;

  const _TableTile({
    required this.table,
    this.tableOrders = const [],
    this.activeOrder,
    this.totalAmount = 0,
  });

  bool get _hasReadyOrder =>
      tableOrders.any((o) => o.status == OrderStatus.ready);

  bool _canManageTables(BuildContext context) {
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthVerified) return false;
    return [
      UserRole.owner,
      UserRole.manager,
      UserRole.superAdmin,
    ].contains(authState.role);
  }

  void _markTableClean(BuildContext context) {
    final authState = context.read<AuthCubit>().state;
    if (authState is AuthVerified) {
      context.read<TableCubit>().updateTableStatus(
        authState.hotelId,
        table.id,
        TableStatus.available,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = AppStrings.langOf(context);
    final statusColor = tableStatusColor(table.status);
    final hasReady = _hasReadyOrder;
    final borderColor = hasReady ? Colors.green : statusColor.withOpacity(0.3);
    final duration = activeOrder != null
        ? DateTime.now().difference(activeOrder!.timestamp)
        : null;
    final durationStr = duration != null ? '${duration.inMinutes}m' : '';

    return InkWell(
      onTap: () {
        if (table.status == TableStatus.reserved) {
          context.go('${OrderTakingScreen.routeName}?tableId=${table.id}');
          return;
        }
        _showTableQuickActions(context, lang);
      },
      onLongPress: () {
        if (!_canManageTables(context)) return;
        _showManagerActions(context);
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: hasReady ? Colors.green : borderColor,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: (hasReady ? Colors.green : statusColor)
                    .withValues(alpha: 0.12),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Crisp top status strip
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 5,
                child: ColoredBox(
                  color: hasReady ? Colors.green : statusColor,
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          table.tableCode,
                          style: AppDesign.titleLarge.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (hasReady)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            AppStrings.t(lang, 'ready').toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      else if (duration != null)
                        Text(
                          durationStr,
                          style: AppDesign.bodySmall.copyWith(
                            color: AppDesign.neutral500,
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                  if (activeOrder != null) ...[
                    Row(
                      children: [
                        const Icon(
                          Icons.people,
                          size: 14,
                          color: AppDesign.neutral500,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Pax: ${activeOrder!.paxCount}',
                          style: AppDesign.bodySmall,
                        ),
                        if (hasReady && duration != null) ...[
                          const Spacer(),
                          Text(
                            durationStr,
                            style: AppDesign.bodySmall.copyWith(
                              color: AppDesign.neutral500,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹${totalAmount.toStringAsFixed(0)}',
                      style: AppDesign.titleMedium.copyWith(
                        color: AppDesign.primaryStart,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ] else ...[
                    Text(
                      'Cap: ${table.minCapacity}-${table.maxCapacity}',
                      style: AppDesign.bodySmall.copyWith(
                        color: AppDesign.neutral400,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      table.status.displayName,
                      style: AppDesign.bodySmall.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (table.status == TableStatus.cleaning)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: PremiumButton.outline(
                          label: AppStrings.t(lang, 'markClean'),
                          onPressed: () => _markTableClean(context),
                          isFullWidth: true,
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  void _showTableQuickActions(BuildContext context, AppLanguage lang) {
    final readyOrders = tableOrders
        .where((o) => o.status == OrderStatus.ready)
        .toList();

    showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Text(
                      'Table ${table.tableCode}',
                      style: AppDesign.titleMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      table.status.displayName,
                      style: AppDesign.bodySmall.copyWith(
                        color: tableStatusColor(table.status),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              if (table.status == TableStatus.available) ...[
                ListTile(
                  leading: const Icon(
                    Icons.add_circle_outline,
                    color: AppDesign.primaryStart,
                  ),
                  title: const Text('Take Order'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    context.go('${OrderTakingScreen.routeName}?tableId=${table.id}');
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.event_seat_outlined,
                    color: Colors.indigo,
                  ),
                  title: const Text('Reserve Table'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    context.go('/reservations');
                  },
                ),
              ] else if (table.status == TableStatus.cleaning) ...[
                ListTile(
                  leading: const Icon(Icons.check_circle, color: Colors.green),
                  title: Text(AppStrings.t(lang, 'markClean')),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _markTableClean(context);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.checklist,
                    color: AppDesign.primaryStart,
                  ),
                  title: const Text('Open Checklists'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    context.push(ChecklistListScreen.routeName);
                  },
                ),
              ] else ...[
                if (readyOrders.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.room_service, color: Colors.green),
                    title: Text(
                      readyOrders.length == 1
                          ? AppStrings.t(lang, 'markServed')
                          : '${AppStrings.t(lang, 'markServed')} (${readyOrders.length})',
                    ),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      final orderCubit = context.read<OrderCubit>();
                      for (final order in readyOrders) {
                        final unservedItemIds = order.items
                            .where(
                              (i) =>
                                  i.kdsStatus != KdsStatus.served &&
                                  i.kdsStatus != KdsStatus.cancelled,
                            )
                            .map((i) => i.id)
                            .toList();
                        if (unservedItemIds.isNotEmpty) {
                          orderCubit.batchUpdateItemKdsStatus(
                            order.id,
                            unservedItemIds,
                            KdsStatus.served,
                          );
                        } else {
                          orderCubit.updateStatus(order.id, OrderStatus.served);
                        }
                      }
                    },
                  ),
                ListTile(
                  leading: const Icon(
                    Icons.add_circle_outline,
                    color: AppDesign.primaryStart,
                  ),
                  title: const Text('Add Items / New Order'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    context.go('${OrderTakingScreen.routeName}?tableId=${table.id}');
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.receipt_long,
                    color: AppDesign.neutral700,
                  ),
                  title: Text(AppStrings.t(lang, 'viewOrders')),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    context.go(
                      '${OrderHistoryScreen.routeName}?tableId=${table.id}',
                    );
                  },
                ),
                if (tableOrders.isNotEmpty)
                  ListTile(
                    leading: const Icon(
                      Icons.swap_horiz,
                      color: AppDesign.primaryStart,
                    ),
                    title: Text(AppStrings.t(lang, 'transferTable')),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _showTransferTableDialog(context, lang);
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.payment, color: Colors.orange),
                  title: Text(
                    table.status == TableStatus.billed
                        ? 'Take Payment'
                        : 'Generate Bill',
                  ),
                  onTap: () {
                    final hasActiveItems = tableOrders.any(
                      (o) => o.items.any(
                        (i) => i.kdsStatus != KdsStatus.cancelled,
                      ),
                    );
                    Navigator.pop(sheetContext);
                    if (tableOrders.isEmpty || !hasActiveItems) {
                      CustomSnackbar.showError(
                        context,
                        'Cannot generate bill — no items ordered for this table yet.',
                      );
                      return;
                    }
                    final tableNum = Uri.encodeComponent(table.tableCode);
                    context.push(
                      '${BillingScreen.routeName}?tableId=${table.id}&tableNumber=$tableNum',
                      extra: tableOrders,
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _showTransferTableDialog(BuildContext context, AppLanguage lang) {
    final tableState = context.read<TableCubit>().state;
    final availableTables = tableState is TableLoaded
        ? tableState.tables
              .where(
                (t) => t.status == TableStatus.available && t.id != table.id,
              )
              .toList()
        : <TableEntity>[];

    final allItems = tableOrders.expand((o) => o.items).toList();
    final pendingCount = allItems
        .where((i) => i.kdsStatus == KdsStatus.pending)
        .length;
    final preparingCount = allItems
        .where(
          (i) =>
              i.kdsStatus == KdsStatus.fired ||
              i.kdsStatus == KdsStatus.preparing ||
              i.kdsStatus == KdsStatus.delayed,
        )
        .length;
    final readyCount = allItems
        .where((i) => i.kdsStatus == KdsStatus.ready)
        .length;
    final servedCount = allItems
        .where((i) => i.kdsStatus == KdsStatus.served)
        .length;

    TableEntity? selectedTable = availableTables.isNotEmpty
        ? availableTables.first
        : null;
    bool markOldCleaning = true;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: Text(
                '${AppStrings.t(lang, 'transferTable')} ${table.tableCode}',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order Impact (${tableOrders.length} active)',
                      style: AppDesign.bodySmall.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppDesign.neutral700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _buildImpactBadge('Pending', pendingCount, Colors.grey),
                        _buildImpactBadge(
                          'Preparing',
                          preparingCount,
                          Colors.orange,
                        ),
                        _buildImpactBadge('Ready', readyCount, Colors.green),
                        _buildImpactBadge('Served', servedCount, Colors.blue),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Current Total: ₹${totalAmount.toStringAsFixed(0)}',
                      style: AppDesign.titleMedium.copyWith(
                        color: AppDesign.primaryStart,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(height: 24),
                    if (availableTables.isEmpty)
                      Text(
                        'No available destination tables right now.',
                        style: AppDesign.bodyMedium.copyWith(
                          color: AppDesign.neutral500,
                        ),
                      )
                    else
                      DropdownButtonFormField<TableEntity>(
                        initialValue: selectedTable,
                        decoration: const InputDecoration(
                          labelText: 'Destination Table',
                          border: OutlineInputBorder(),
                        ),
                        items: availableTables.map((t) {
                          return DropdownMenuItem<TableEntity>(
                            value: t,
                            child: Text(
                              '${t.tableCode} (Cap: ${t.minCapacity}-${t.maxCapacity})',
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setDialogState(() => selectedTable = value);
                        },
                      ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Mark old table as Cleaning'),
                      value: markOldCleaning,
                      onChanged: (value) {
                        setDialogState(() => markOldCleaning = value);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(AppStrings.t(lang, 'cancel')),
                ),
                ElevatedButton(
                  onPressed: selectedTable == null
                      ? null
                      : () async {
                          final authState = context.read<AuthCubit>().state;
                          final destination = selectedTable!;
                          final messenger = ScaffoldMessenger.of(context);
                          final orderCubit = context.read<OrderCubit>();
                          final hotelId = authState is AuthVerified
                              ? authState.hotelId
                              : table.hotelId;
                          final performedBy = authState is AuthVerified
                              ? (authState.user?.id ?? authState.userId)
                              : 'unknown';

                          Navigator.pop(dialogContext);

                          await orderCubit.transferOrdersToTable(
                            hotelId: hotelId,
                            fromTableId: table.id,
                            toTableId: destination.id,
                            toTableCode: destination.tableCode,
                            performedBy: performedBy,
                            markOldCleaning: markOldCleaning,
                          );

                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'Transferred ${table.tableCode} → ${destination.tableCode}',
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );
                        },
                  child: const Text('Confirm Transfer'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildImpactBadge(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  void _showManagerActions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Manage Table ${table.tableCode}',
                  style: AppDesign.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.check_circle, color: Colors.green),
                title: const Text('Force Available'),
                onTap: () {
                  final authState = context.read<AuthCubit>().state;
                  if (authState is AuthVerified) {
                    context.read<TableCubit>().updateTableStatus(
                      authState.hotelId,
                      table.id,
                      TableStatus.available,
                    );
                  }
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.cleaning_services,
                  color: Colors.blueGrey,
                ),
                title: const Text('Mark Cleaning'),
                onTap: () {
                  final authState = context.read<AuthCubit>().state;
                  if (authState is AuthVerified) {
                    context.read<TableCubit>().updateTableStatus(
                      authState.hotelId,
                      table.id,
                      TableStatus.cleaning,
                    );
                  }
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.lock_clock, color: Colors.indigo),
                title: const Text('Mark Reserved'),
                onTap: () {
                  final authState = context.read<AuthCubit>().state;
                  if (authState is AuthVerified) {
                    context.read<TableCubit>().updateTableStatus(
                      authState.hotelId,
                      table.id,
                      TableStatus.reserved,
                    );
                  }
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
