import 'package:flutter/material.dart';
import 'package:hotel_manager/core/utils/build_context_ext.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/features/orders/logic/order_cubit.dart';
import 'package:hotel_manager/features/billing/logic/billing_cubit.dart';
import 'package:hotel_manager/features/billing/logic/billing_state.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';
import 'package:hotel_manager/theme/app_design.dart';
import 'package:hotel_manager/component/feedback/custom_snackbar.dart';
import 'package:hotel_manager/core/services/pdf_service.dart';
import 'package:hotel_manager/core/services/database_service.dart';
import 'package:hotel_manager/features/orders/presentation/widgets/apply_offer_dialog.dart';
import 'package:hotel_manager/features/orders/presentation/widgets/order_detail_dialog.dart';
import 'package:hotel_manager/features/orders/presentation/widgets/payment_dialog.dart';

import '../cubit/order_history_cubit.dart';
import '../cubit/order_history_state.dart';
import '../widgets/order_history_filter_bar.dart';
import '../widgets/order_history_card.dart';

class OrderHistoryScreen extends StatefulWidget {
  static const String routeName = '/order-history';
  final String? initialBookingId;
  final String? initialTableId;

  const OrderHistoryScreen({
    super.key,
    this.initialBookingId,
    this.initialTableId,
  });

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  void _initializeData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final hotelId = context.hotelId;
      final orderCubit = context.read<OrderCubit>();
      final billingCubit = context.read<BillingCubit>();
      final historyCubit = context.read<OrderHistoryCubit>();

      final tableId = widget.initialTableId;
      final hasTableFilter = tableId != null && tableId.isNotEmpty;

      // Set initial booking / table filter if provided (clear stale tableId when omitted)
      if (widget.initialBookingId != null || hasTableFilter) {
        historyCubit.updateFilters(
          showOnlyUnpaid: false,
          selectedStatus: null,
          clearStatus: true,
          selectedTableId: hasTableFilter ? tableId : null,
          clearTableId: !hasTableFilter,
          customerQuery: '',
          startDate: null,
          endDate: null,
        );
      } else {
        historyCubit.updateFilters(clearTableId: true);
      }

      // Ensure data is loaded
      if (orderCubit.state is OrderInitial || orderCubit.state is OrderError) {
        orderCubit.loadOrderHistory(hotelId);
      } else if (orderCubit.state is OrderLoaded) {
        historyCubit.applyFilters((orderCubit.state as OrderLoaded).orders);
      }

      if (billingCubit.state is BillingInitial) {
        billingCubit.loadBillingData(hotelId: hotelId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final allOrders = context.watch<OrderCubit>().state is OrderLoaded
        ? (context.watch<OrderCubit>().state as OrderLoaded).orders
        : <Order>[];

    return BlocListener<OrderCubit, OrderState>(
      listener: (context, state) {
        if (state is OrderLoaded) {
          context.read<OrderHistoryCubit>().applyFilters(state.orders);
        }
      },
      child: BlocBuilder<OrderHistoryCubit, OrderHistoryState>(
        builder: (context, historyState) {
          final cubit = context.read<OrderHistoryCubit>();

          return Scaffold(
            backgroundColor: AppDesign.neutral50,
            appBar: AppBar(
              title: const Text('Order History'),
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
                  icon: const Icon(
                    Icons.info_outline,
                    color: AppDesign.primaryStart,
                  ),
                  onPressed: () => _showStatusGuide(context),
                  tooltip: 'How to use Order History',
                ),
              ],
            ),
            body: Column(
              children: [
                OrderHistoryFilterBar(
                  customerQuery: historyState.customerQuery,
                  selectedStatus: historyState.selectedStatus,
                  showOnlyUnpaid: historyState.showOnlyUnpaid,
                  startDate: historyState.startDate,
                  endDate: historyState.endDate,
                  onSearchChanged: (q) => cubit.updateFilters(
                    customerQuery: q,
                    allOrders: allOrders,
                  ),
                  onStatusChanged: (s) => cubit.updateFilters(
                    selectedStatus: s,
                    clearStatus: s == null,
                    allOrders: allOrders,
                  ),
                  onUnpaidToggle: (u) => cubit.updateFilters(
                    showOnlyUnpaid: u,
                    allOrders: allOrders,
                  ),
                  onSelectDateRange: () =>
                      _selectDateRange(context, cubit, allOrders),
                  onClearDateRange: () => cubit.clearDateRange(allOrders),
                ),
                Expanded(
                  child: _buildOrderList(
                    context,
                    context.watch<OrderCubit>().state,
                    historyState,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrderList(
    BuildContext context,
    OrderState orderState,
    OrderHistoryState historyState,
  ) {
    if (orderState is OrderLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (orderState is OrderLoaded) {
      final orders = widget.initialBookingId != null
          ? historyState.filteredOrders
                .where((o) => o.bookingId == widget.initialBookingId)
                .toList()
          : historyState.filteredOrders;

      if (orders.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 64,
                color: AppDesign.neutral400,
              ),
              const SizedBox(height: 16),
              Text(
                historyState.showOnlyUnpaid
                    ? 'No unpaid orders found'
                    : 'No orders yet',
                style: AppDesign.bodyLarge.copyWith(
                  color: AppDesign.neutral600,
                ),
              ),
            ],
          ),
        );
      }

      return BlocBuilder<BillingCubit, BillingState>(
        builder: (context, billingState) {
          final taxRules = billingState is BillingLoaded
              ? billingState.taxRules
              : <TaxRule>[];
          final scRules = billingState is BillingLoaded
              ? billingState.serviceChargeRules
              : <ServiceChargeRule>[];
          final offers = billingState is BillingLoaded
              ? billingState.offers
              : <Offer>[];
          final bills = billingState is BillingLoaded
              ? billingState.bills
              : <Bill>[];

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final order = orders[index];
              final bill = bills.cast<Bill?>().firstWhere(
                (b) => b!.orderIds.contains(order.id),
                orElse: () => null,
              );

              return OrderHistoryCard(
                order: order,
                bill: bill,
                taxRules: taxRules,
                serviceChargeRules: scRules,
                allOffers: offers,
                onPrintBill: () => _printBill(context, order),
                onRemoveItem: (itemId) => _removeItem(context, order, itemId),
                onApplyOffer: () => _showApplyOfferDialog(context, order),
                onRemoveOffer: () => _removeOffer(context, order),
                onViewDetails: () => _showDetails(context, order, bill),
                onGenerateBill: () => _generateBill(context, order),
                onAddPayment: () => _showPaymentDialog(context, bill!),
                onCancelOrder: () => _cancelOrder(context, order),
                onMarkServed: () => _markOrderServed(context, order),
              );
            },
          );
        },
      );
    }

    if (orderState is OrderError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error: ${orderState.message}'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () =>
                  context.read<OrderCubit>()..loadOrderHistory(context.hotelId),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  // --- UI Helpers / Dialogs ---

  void _showStatusGuide(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Order History Guide'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '💡 Status Indicators:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _buildGuideItem('Pending', 'Order added, not yet cooking.'),
            _buildGuideItem('Cooking', 'Currently being prepared.'),
            _buildGuideItem('Ready', 'Ready to be served to guest.'),
            _buildGuideItem('Served', 'Order reached the table.'),
            const Divider(),
            _buildGuideItem(
              'Generate Bill',
              'Calculate taxes & service charge.',
            ),
            _buildGuideItem(
              'Add Payment',
              'Record guest payment & close order.',
            ),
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

  Widget _buildGuideItem(String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(
            desc,
            style: TextStyle(color: AppDesign.neutral600, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Future<void> _selectDateRange(
    BuildContext context,
    OrderHistoryCubit cubit,
    List<Order> allOrders,
  ) async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange:
          cubit.state.startDate != null && cubit.state.endDate != null
          ? DateTimeRange(
              start: cubit.state.startDate!,
              end: cubit.state.endDate!,
            )
          : null,
    );
    if (range != null) {
      cubit.updateFilters(
        startDate: range.start,
        endDate: range.end,
        allOrders: allOrders,
      );
    }
  }

  void _printBill(BuildContext context, Order order) {
    final billingState = context.read<BillingCubit>().state;
    if (billingState is BillingLoaded) {
      final bill = billingState.bills.cast<Bill?>().firstWhere(
        (b) => b!.orderIds.contains(order.id),
        orElse: () => null,
      );
      PdfService.generateOrderBill(order, bill);
    } else {
      PdfService.generateOrderBill(order, null);
    }
  }

  static const List<String> _removalReasonSuggestions = [
    'Customer changed mind',
    'Ordered by mistake',
    'Wait too long',
    'Item out of stock',
    'Wrong quantity',
    'Other / Custom',
  ];

  Future<void> _removeItem(
    BuildContext context,
    Order order,
    String itemId,
  ) async {
    final targetItem = order.items.cast<OrderItem?>().firstWhere(
      (i) => i?.id == itemId,
      orElse: () => null,
    );
    if (targetItem == null || targetItem.kdsStatus == KdsStatus.cancelled) {
      return;
    }

    final activeCount = order.items
        .where((i) => i.kdsStatus != KdsStatus.cancelled)
        .length;
    final isLastActiveItem = activeCount <= 1;

    final reason = await _showRemoveItemReasonDialog(
      context,
      itemName: '${targetItem.quantity}x ${targetItem.name}',
      isLastActiveItem: isLastActiveItem,
    );
    if (reason == null || reason.trim().isEmpty || !context.mounted) return;

    final authState = context.read<AuthCubit>().state;
    final performedBy = authState is AuthVerified ? authState.userId : 'staff';

    await context.read<OrderCubit>().removeItemFromOrder(
      order.id,
      itemId,
      reason: reason.trim(),
      performedBy: performedBy,
    );
    if (context.mounted) {
      CustomSnackbar.showSuccess(context, 'Item cancelled & logged');
    }
  }

  Future<String?> _showRemoveItemReasonDialog(
    BuildContext context, {
    required String itemName,
    required bool isLastActiveItem,
  }) async {
    String? selectedReason;
    final customController = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final isCustom = selectedReason == 'Other / Custom';
          final effectiveReason = isCustom
              ? customController.text.trim()
              : (selectedReason ?? '').trim();
          final canConfirm = effectiveReason.isNotEmpty;

          return AlertDialog(
            title: Text('Cancel $itemName?'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select a reason for audit tracking:',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _removalReasonSuggestions.map((option) {
                      return ChoiceChip(
                        label: Text(option),
                        selected: selectedReason == option,
                        onSelected: (selected) {
                          setDialogState(() {
                            selectedReason = selected ? option : null;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  if (isCustom) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: customController,
                      autofocus: true,
                      maxLength: 120,
                      decoration: const InputDecoration(
                        labelText: 'Custom reason',
                        hintText: 'Enter why this item is cancelled',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => setDialogState(() {}),
                    ),
                  ],
                  if (isLastActiveItem) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.orange.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 16,
                            color: Colors.orange,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Order will be marked Cancelled (kept in history for audit)',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Keep Item'),
              ),
              TextButton(
                onPressed: canConfirm
                    ? () => Navigator.pop(dialogContext, effectiveReason)
                    : null,
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Confirm Cancel'),
              ),
            ],
          );
        },
      ),
    );
    customController.dispose();
    return result;
  }

  void _showApplyOfferDialog(BuildContext context, Order order) {
    showDialog(
      context: context,
      builder: (context) => ApplyOfferDialog(
        orderId: order.id,
        onApply: (offer) {
          context.read<OrderCubit>().applyOfferToOrder(order.id, offer);
          CustomSnackbar.showSuccess(context, 'Offer "${offer.name}" applied!');
        },
      ),
    );
  }

  void _removeOffer(BuildContext context, Order order) {
    context.read<OrderCubit>().removeOfferFromOrder(order.id);
    CustomSnackbar.showSuccess(context, 'Offer removed!');
  }

  void _showDetails(BuildContext context, Order order, Bill? bill) {
    showDialog(
      context: context,
      builder: (_) => OrderDetailDialog(order: order, bill: bill),
    );
  }

  void _cancelOrder(BuildContext context, Order order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Order?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<OrderCubit>().cancelOrder(order.id);
      if (context.mounted) {
        CustomSnackbar.showSuccess(context, 'Order cancelled');
      }
    }
  }

  void _showPaymentDialog(BuildContext context, Bill bill) {
    showDialog(
      context: context,
      builder: (context) => BlocProvider.value(
        value: context.read<BillingCubit>(),
        child: PaymentDialog(bill: bill),
      ),
    );
  }

  Future<void> _markOrderServed(BuildContext context, Order order) async {
    final orderCubit = context.read<OrderCubit>();
    final unservedItemIds = order.items
        .where(
          (i) =>
              i.kdsStatus != KdsStatus.served &&
              i.kdsStatus != KdsStatus.cancelled,
        )
        .map((i) => i.id)
        .toList();

    if (unservedItemIds.isNotEmpty) {
      await orderCubit.batchUpdateItemKdsStatus(
        order.id,
        unservedItemIds,
        KdsStatus.served,
      );
    } else {
      await orderCubit.updateStatus(order.id, OrderStatus.served);
    }

    if (context.mounted) {
      CustomSnackbar.showSuccess(
        context,
        'Table ${order.tableNumber} marked as served!',
      );
    }
  }

  Future<void> _generateBill(BuildContext context, Order order) async {
    final billingState = context.read<BillingCubit>().state;
    if (billingState is! BillingLoaded || billingState.taxRules.isEmpty) {
      CustomSnackbar.showWarning(context, 'Billing rules not loaded.');
      return;
    }

    String? finalCustomerId = order.customerId;

    if (order.bookingId != null && order.customerId == null) {
      try {
        final dbService = context.read<DatabaseService>();
        final authState = context.read<AuthCubit>().state;
        final hotelId = authState is AuthVerified
            ? authState.hotelId
            : 'default';
        final booking = await dbService.getBookingById(
          hotelId,
          order.bookingId!,
        );
        if (booking?.customerId != null) {
          finalCustomerId = booking!.customerId;
        }
      } catch (e) {
        debugPrint('Error fetching booking: $e');
      }
    }

    if (!context.mounted) return;

    try {
      final authState = context.read<AuthCubit>().state;
      final hotelId = authState is AuthVerified ? authState.hotelId : 'default';

      await context.read<BillingCubit>().createBill(
        hotelId: hotelId,
        tableId: order.tableId,
        orders: [order],
        taxRuleId: billingState.taxRules.first.id,
        serviceChargeRuleId: billingState.serviceChargeRules.isNotEmpty
            ? billingState.serviceChargeRules.first.id
            : null,
        roomId: order.roomId,
        bookingId: order.bookingId,
        customerId: finalCustomerId,
      );
      if (context.mounted) {
        CustomSnackbar.showSuccess(context, 'Bill generated successfully!');
      }
    } catch (e) {
      if (context.mounted) {
        CustomSnackbar.showError(context, 'Error generating bill: $e');
      }
    }
  }
}
