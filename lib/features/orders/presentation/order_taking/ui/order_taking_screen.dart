import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hotel_manager/core/localization/app_language_cubit.dart';
import 'package:hotel_manager/core/localization/app_strings.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/theme/app_design.dart';
import 'package:hotel_manager/features/orders/logic/order_cubit.dart';
import 'package:hotel_manager/features/orders/presentation/order_history/ui/order_history_screen.dart';
import 'package:hotel_manager/features/rooms/logic/room_cubit.dart';
import 'package:hotel_manager/features/table_mgmt/logic/table_cubit.dart';
import 'package:hotel_manager/features/table_mgmt/logic/table_state.dart';
import 'package:hotel_manager/features/orders/presentation/widgets/menu_item_card.dart';
import 'package:hotel_manager/features/orders/presentation/widgets/order_item_dialog.dart';
import 'package:hotel_manager/features/orders/presentation/widgets/order_selection_header.dart';
import 'package:hotel_manager/features/orders/presentation/widgets/category_filter_chips.dart';
import 'package:hotel_manager/features/table_mgmt/ui/table_dashboard_screen.dart';
import 'package:hotel_manager/component/buttons/premium_button.dart';
import 'package:hotel_manager/features/settings/data/repositories/settings_repository.dart';

import '../cubit/order_taking_cubit.dart';
import '../cubit/order_taking_state.dart';
import '../widgets/order_taking_cart_sheet.dart';
import '../widgets/order_guest_info.dart';
import '../widgets/order_taking_fab.dart';
import 'package:hotel_manager/features/auth/logic/auth_cubit.dart';
import 'package:hotel_manager/features/auth/logic/auth_state.dart';

class OrderTakingScreen extends StatefulWidget {
  final String? tableId;
  final String? roomId;

  const OrderTakingScreen({super.key, this.tableId, this.roomId});

  static const String routeName = '/order';

  @override
  State<OrderTakingScreen> createState() => _OrderTakingScreenState();
}

class _OrderTakingScreenState extends State<OrderTakingScreen> {
  final TextEditingController _orderNotesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authState = context.read<AuthCubit>().state;
      if (authState is AuthVerified) {
        context.read<TableCubit>().loadTables(authState.hotelId);
        context.read<RoomCubit>().loadRooms(authState.hotelId);
      }
    });
  }

  @override
  void dispose() {
    _orderNotesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = AppStrings.langOf(context);
    return BlocProvider(
      create: (context) {
        final authState = context.read<AuthCubit>().state;
        return OrderTakingCubit(
          settingsRepository: context.read<SettingsRepository>(),
          hotelId: authState is AuthVerified ? authState.hotelId : '',
          initialTableId: widget.tableId,
          initialRoomId: widget.roomId,
        );
      },
      child: BlocBuilder<OrderTakingCubit, OrderTakingState>(
        builder: (context, state) {
          final cubit = context.read<OrderTakingCubit>();

          return Scaffold(
            backgroundColor: AppDesign.neutral50,
            appBar: AppBar(
              title: Text(AppStrings.t(lang, 'newOrder')),
              backgroundColor: Colors.white,
              elevation: 0,
              centerTitle: false,
              titleTextStyle: AppDesign.headlineSmall.copyWith(
                color: AppDesign.neutral900,
              ),
              iconTheme: const IconThemeData(color: AppDesign.neutral900),
              actions: [
                IconButton(
                  icon: const Icon(Icons.history),
                  onPressed: () => context.push(OrderHistoryScreen.routeName),
                  tooltip: 'Order History',
                ),
              ],
            ),
            body: Column(
              children: [
                _buildHeader(cubit, state),
                CategoryFilterChips(
                  selectedCategory: state.selectedCategory,
                  onCategorySelected: cubit.updateCategory,
                ),
                Expanded(child: _buildMenuGrid(context, cubit, state, lang)),
              ],
            ),
            floatingActionButton: state.cart.isNotEmpty
                ? OrderTakingFAB(
                    totalItems: state.totalItems,
                    totalAmount: state.totalAmount,
                    onPressed: () => _showCartSheet(context, cubit, lang),
                  )
                : null,
          );
        },
      ),
    );
  }

  Widget _buildHeader(OrderTakingCubit cubit, OrderTakingState state) {
    return BlocBuilder<TableCubit, TableState>(
      builder: (context, tableState) {
        final tables = tableState is TableLoaded
            ? tableState.tables
            : <TableEntity>[];

        return BlocBuilder<RoomCubit, RoomState>(
          builder: (context, roomState) {
            String? guestName;
            if (state.orderType == 'Room' &&
                state.selectedRoom != null &&
                roomState is RoomLoaded) {
              final matchingRooms = roomState.rooms.where(
                (r) => r.roomNumber == state.selectedRoom,
              );
              if (matchingRooms.isNotEmpty) {
                final booking = roomState.activeBookings[matchingRooms.first.id];
                guestName = booking?.guestName;
              }
            }

            return Column(
              children: [
                OrderSelectionHeader(
                  orderType: state.orderType,
                  selectedTableId: state.selectedTableId,
                  selectedRoom: state.selectedRoom,
                  paxCount: state.paxCount,
                  tables: tables,
                  onOrderTypeChanged: cubit.updateOrderType,
                  onTableChanged: cubit.updateTable,
                  onRoomChanged: cubit.updateRoom,
                  onPaxChanged: cubit.updatePax,
                  onCustomerChanged: cubit.updateCustomer,
                  selectedCustomer: state.selectedCustomer,
                  onSearch: cubit.updateSearchQuery,
                ),
                if (guestName != null) OrderGuestInfo(guestName: guestName),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildMenuGrid(
    BuildContext context,
    OrderTakingCubit cubit,
    OrderTakingState state,
    AppLanguage lang,
  ) {
    final items = state.filteredItems;
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 48, color: AppDesign.neutral400),
            const SizedBox(height: 16),
            Text(
              AppStrings.t(lang, 'noItemsFound'),
              style: AppDesign.bodyLarge.copyWith(color: AppDesign.neutral500),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 1200
            ? 5
            : (constraints.maxWidth > 600 ? 3 : 2);

        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: 0.88,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            final qtyInCart = state.cart
                .where((c) => c.menuItemId == item.id)
                .fold<int>(0, (sum, c) => sum + c.quantity);
            return MenuItemCard(
              item: item,
              quantityInCart: qtyInCart,
              onTap: () => _quickAddItem(cubit, item),
              onQuickAdd: () => _quickAddItem(cubit, item),
              onQuickRemove: () => _quickRemoveItem(cubit, item),
              onEdit: () => _showAddToOrderDialog(context, cubit, item),
            );
          },
        );
      },
    );
  }

  CourseType _inferCourse(MenuCategory category) {
    switch (category) {
      case MenuCategory.starter:
        return CourseType.starters;
      case MenuCategory.mainCourse:
        return CourseType.mains;
      case MenuCategory.dessert:
        return CourseType.desserts;
      case MenuCategory.drink:
      case MenuCategory.alcohol:
        return CourseType.drinks;
    }
  }

  void _quickAddItem(OrderTakingCubit cubit, MenuItem item) {
    cubit.addToCart(item, 1, null, _inferCourse(item.category));
  }

  void _quickRemoveItem(OrderTakingCubit cubit, MenuItem item) {
    final cart = cubit.state.cart;
    // Prefer decrementing an un-noted item first
    int idx = cart.lastIndexWhere(
      (i) => i.menuItemId == item.id && (i.notes == null || i.notes!.isEmpty),
    );
    if (idx == -1) {
      idx = cart.lastIndexWhere((i) => i.menuItemId == item.id);
    }
    if (idx == -1) return;
    final entry = cart[idx];
    if (entry.quantity > 1) {
      cubit.updateCartItem(idx, entry.quantity - 1, entry.notes);
    } else {
      cubit.removeFromCart(entry);
    }
  }

  void _showAddToOrderDialog(
    BuildContext context,
    OrderTakingCubit cubit,
    MenuItem item,
  ) {
    showDialog(
      context: context,
      builder: (_) => OrderItemDialog(
        item: item,
        onConfirm: (quantity, notes, course) {
          cubit.addToCart(item, quantity, notes, course);
        },
      ),
    );
  }

  void _showCartSheet(
    BuildContext context,
    OrderTakingCubit cubit,
    AppLanguage lang,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => BlocProvider.value(
          value: cubit,
          child: BlocBuilder<OrderTakingCubit, OrderTakingState>(
            builder: (context, state) {
              return OrderTakingCartSheet(
                scrollController: controller,
                cart: state.cart,
                orderNotesController: _orderNotesController,
                totalAmount: state.totalAmount,
                orderType: state.orderType,
                selectedTableId: state.selectedTableId,
                selectedRoom: state.selectedRoom,
                paxCount: state.paxCount,
                selectedCustomer: state.selectedCustomer,
                onEditItem: (index) => _editCartItem(context, cubit, index, lang),
                onRemoveItem: cubit.removeFromCart,
                onPlaceOrder: () => _handlePlaceOrder(context, cubit, lang),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _handlePlaceOrder(
    BuildContext context,
    OrderTakingCubit cubit,
    AppLanguage lang,
  ) async {
    final state = cubit.state;

    if (state.orderType != 'Takeaway' &&
        state.selectedTableId == null &&
        state.selectedRoom == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a Table or Room'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Prepare table details
    final String tableId = state.orderType == 'Table'
        ? state.selectedTableId!
        : (state.orderType == 'Room'
              ? 'room_${state.selectedRoom}'
              : 'takeaway_${DateTime.now().millisecondsSinceEpoch}');

    String tableNumber = '';
    if (state.orderType == 'Table') {
      final tableState = context.read<TableCubit>().state;
      if (tableState is! TableLoaded) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tables are still loading. Please try again.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      final matchingTables = tableState.tables.where(
        (t) => t.id == state.selectedTableId,
      );
      if (matchingTables.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Selected table not found'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      tableNumber = matchingTables.first.tableCode;
    } else if (state.orderType == 'Room') {
      tableNumber = 'Room ${state.selectedRoom}';
    } else {
      tableNumber = 'Takeaway';
    }

    // Read dependencies before any async gap
    final orderCubit = context.read<OrderCubit>();
    final roomCubit = context.read<RoomCubit>();
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthVerified) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session expired. Please sign in again.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    final hotelId = authState.hotelId;

    // Auto-merge into active pending order for this table without blocking dialog
    final existingOrders = orderCubit.getOrdersForTable(tableId);
    final hasActiveOrder = existingOrders.any(
      (o) =>
          o.status != OrderStatus.served &&
          o.status != OrderStatus.cancelled &&
          o.paymentStatus != PaymentStatus.paid,
    );

    if (!mounted) return;

    // Room info
    String? guestName;
    String? roomId;
    String? bookingId;
    final roomState = roomCubit.state;
    if (state.orderType == 'Room' &&
        state.selectedRoom != null &&
        roomState is RoomLoaded) {
      final matchingRooms = roomState.rooms.where(
        (r) => r.roomNumber == state.selectedRoom,
      );
      if (matchingRooms.isNotEmpty) {
        final room = matchingRooms.first;
        roomId = room.id;
        final activeBooking = roomState.activeBookings[room.id];
        guestName = activeBooking?.guestName;
        bookingId = activeBooking?.id;
      }
    }

    final order = Order(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      hotelId: hotelId,
      tableId: tableId,
      tableNumber: tableNumber,
      items: List.from(state.cart),
      status: OrderStatus.pending,
      createdOn: DateTime.now(),
      paxCount: state.paxCount,
      priority: OrderPriority.normal,
      guestName: guestName ?? state.selectedCustomer?.name,
      phone: state.selectedCustomer?.phone,
      customerId: state.selectedCustomer?.id,
      roomId: roomId,
      bookingId: bookingId,
      paymentMethod: PaymentMethod.cash,
      paymentStatus: PaymentStatus.pending,
      orderNotes: _orderNotesController.text.trim().isEmpty
          ? null
          : _orderNotesController.text.trim(),
    );

    orderCubit.addOrder(order);

    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    Navigator.pop(context); // Close sheet
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          hasActiveOrder ? 'Added to $tableNumber' : 'Order sent to $tableNumber',
        ),
        backgroundColor: Colors.green,
        action: SnackBarAction(
          label: AppStrings.t(lang, 'tablesShortcut'),
          textColor: Colors.white,
          onPressed: () => router.go(TableDashboardScreen.routeName),
        ),
      ),
    );
    cubit.clearCart();
    _orderNotesController.clear();
  }

  void _editCartItem(
    BuildContext context,
    OrderTakingCubit cubit,
    int index,
    AppLanguage lang,
  ) {
    final item = cubit.state.cart[index];
    int quantity = item.quantity;
    final notesController = TextEditingController(text: item.notes);
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
          title: Text('Edit ${item.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () {
                      if (quantity > 1) setDialogState(() => quantity--);
                    },
                  ),
                  const SizedBox(width: 16),
                  Text(
                    '$quantity',
                    style: AppDesign.headlineMedium.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 16),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () => setDialogState(() => quantity++),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: notesController,
                decoration: InputDecoration(
                  labelText: 'Notes (Optional)',
                  hintText: 'e.g., Less spicy, no onions',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: AppDesign.neutral50,
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppStrings.t(lang, 'cancel')),
            ),
            PremiumButton.primary(
              label: 'Update',
              onPressed: () {
                cubit.updateCartItem(
                  index,
                  quantity,
                  notesController.text.trim().isEmpty
                      ? null
                      : notesController.text.trim(),
                );
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
