import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/core/services/database_service.dart';
import 'package:hotel_manager/features/settings/data/repositories/settings_repository.dart';
import 'package:hotel_manager/features/offers/domain/repositories/offer_repository.dart';
import 'package:hotel_manager/features/offers/logic/happy_hour_service.dart';
import 'package:hotel_manager/features/inventory/logic/stock_manager_service.dart';
import 'customer_order_state.dart';

class CustomerOrderCubit extends Cubit<CustomerOrderState> {
  static const int maxNotesLength = 200;
  static const int maxCustomerNameLength = 80;
  static const int maxItemQuantity = 50;
  static const int maxPaxCount = 50;
  static const Duration duplicateWindow = Duration(seconds: 10);

  final SettingsRepository _settingsRepository;
  final DatabaseService _databaseService;
  final OfferRepository _offerRepository;
  final StockManagerService? _stockManagerService;
  StreamSubscription? _menuSubscription;
  List<HappyHour> _happyHours = [];
  StreamSubscription? _hhSubscription;
  bool _isSubmitting = false;
  String? _lastCartSignature;
  DateTime? _lastSubmitAt;

  CustomerOrderCubit({
    required SettingsRepository settingsRepository,
    required DatabaseService databaseService,
    required OfferRepository offerRepository,
    StockManagerService? stockManagerService,
    required String hotelId,
    String? initialTableId,
  }) : _settingsRepository = settingsRepository,
       _databaseService = databaseService,
       _offerRepository = offerRepository,
       _stockManagerService = stockManagerService,
       super(CustomerOrderState(
         hotelId: hotelId,
         selectedTableId: initialTableId,
       )) {
    _loadMenuItems(hotelId);
    _loadHappyHours(hotelId);
  }

  void _loadMenuItems(String hotelId) {
    _menuSubscription = _settingsRepository.streamMenuItems(hotelId).listen((
      items,
    ) {
      setMenuItems(items);
    });
  }

  void _loadHappyHours(String hotelId) {
    _hhSubscription = _offerRepository.watchHappyHours(hotelId).listen((hh) {
      _happyHours = hh;
    });
  }

  @override
  Future<void> close() {
    _menuSubscription?.cancel();
    _hhSubscription?.cancel();
    return super.close();
  }

  void setMenuItems(List<MenuItem> items) {
    emit(
      state.copyWith(
        allMenuItems: items,
        filteredItems: _getFilteredList(
          items,
          state.searchQuery,
          state.selectedCategory,
        ),
        status: CustomerOrderStatus.ready,
      ),
    );
  }

  void updateSearchQuery(String query) {
    final sanitized = query.length > maxCustomerNameLength
        ? query.substring(0, maxCustomerNameLength)
        : query;
    emit(
      state.copyWith(
        searchQuery: sanitized,
        filteredItems: _getFilteredList(
          state.allMenuItems,
          sanitized,
          state.selectedCategory,
        ),
      ),
    );
  }

  void updateCategory(MenuCategory? category) {
    emit(
      state.copyWith(
        selectedCategory: category,
        filteredItems: _getFilteredList(
          state.allMenuItems,
          state.searchQuery,
          category,
        ),
      ),
    );
  }

  void updateTable(String? tableId) {
    emit(state.copyWith(selectedTableId: tableId));
  }

  void updatePax(int pax) {
    emit(state.copyWith(paxCount: pax.clamp(1, maxPaxCount)));
  }

  String? _sanitizeNotes(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    return trimmed.length > maxNotesLength
        ? trimmed.substring(0, maxNotesLength)
        : trimmed;
  }

  void addToCart(
    MenuItem item,
    int quantity,
    String? notes,
    CourseType course,
  ) {
    final safeQty = quantity.clamp(1, maxItemQuantity);
    final safeNotes = _sanitizeNotes(notes);
    final cart = List<OrderItem>.from(state.cart);
    final existingIndex = cart.indexWhere(
      (i) =>
          i.menuItemId == item.id && i.notes == safeNotes && i.course == course,
    );

    if (existingIndex != -1) {
      final mergedQty =
          (cart[existingIndex].quantity + safeQty).clamp(1, maxItemQuantity);
      cart[existingIndex] = cart[existingIndex].copyWith(quantity: mergedQty);
    } else {
      cart.add(
        OrderItem.fromMenuItem(
          item,
          quantity: safeQty,
          notes: safeNotes,
          course: course,
        ),
      );
    }
    emit(state.copyWith(cart: cart));
  }

  void removeFromCart(OrderItem item) {
    final cart = state.cart.where((i) => i != item).toList();
    emit(state.copyWith(cart: cart));
  }

  void updateCartItem(int index, int quantity, String? notes) {
    final cart = List<OrderItem>.from(state.cart);
    if (index >= 0 && index < cart.length) {
      cart[index] = cart[index].copyWith(
        quantity: quantity.clamp(1, maxItemQuantity),
        notes: Optional(_sanitizeNotes(notes)),
      );
      emit(state.copyWith(cart: cart));
    }
  }

  void clearCart() {
    emit(state.copyWith(cart: const []));
  }

  String _cartSignature() {
    final parts = state.cart
        .map(
          (i) =>
              '${i.menuItemId}:${i.quantity}:${i.course.name}:${i.notes ?? ''}',
        )
        .toList()
      ..sort();
    return '${state.selectedTableId ?? 'walk_in'}|${state.paxCount}|${parts.join(',')}';
  }

  Future<void> placeOrder() async {
    if (_isSubmitting) return;

    if (state.cart.isEmpty) {
      emit(state.copyWith(
        status: CustomerOrderStatus.error,
        errorMessage: 'Cart is empty',
      ));
      return;
    }

    final signature = _cartSignature();
    final now = DateTime.now();
    if (_lastCartSignature == signature &&
        _lastSubmitAt != null &&
        now.difference(_lastSubmitAt!) < duplicateWindow) {
      return;
    }

    _isSubmitting = true;
    emit(state.copyWith(status: CustomerOrderStatus.submitting));

    try {
      String tableNumber = state.selectedTableId ?? 'Walk-in';
      final tableId = state.selectedTableId ?? 'walk_in';

      if (state.selectedTableId != null) {
        final tables = await _databaseService.getTables(state.hotelId);
        final matchingTables = tables.where(
          (t) => t.id == state.selectedTableId,
        );
        if (matchingTables.isNotEmpty) {
          final table = matchingTables.first;
          if (table.status == TableStatus.billed ||
              table.status == TableStatus.cleaning) {
            emit(state.copyWith(
              status: CustomerOrderStatus.error,
              errorMessage:
                  'Table ${table.tableCode} is currently ${table.status.displayName.toLowerCase()} and cannot accept new orders.',
            ));
            return;
          }
          tableNumber = table.tableCode;
        }
      }

      // Process items: apply happy hour and auto-fire starters/drinks
      final autoFiredItems = <OrderItem>[];
      final processedItems = await Future.wait(
        state.cart.map((item) async {
          var updatedItem = item.copyWith(
            quantity: item.quantity.clamp(1, maxItemQuantity),
            notes: Optional(_sanitizeNotes(item.notes)),
          );

          // Happy Hour Check
          if (item.discountAmount == 0 && !item.isComplimentary) {
            final menuItem = await _databaseService.getMenuItem(
              state.hotelId,
              item.menuItemId,
            );
            if (menuItem != null) {
              final hh = HappyHourService.getActiveHappyHour(
                _happyHours,
                menuItem,
                DateTime.now(),
              );
              updatedItem = HappyHourService.applyHappyHour(updatedItem, hh);
            }
          }

          // Auto-fire starters and drinks for new items
          if (updatedItem.kdsStatus == KdsStatus.pending &&
              (updatedItem.course == CourseType.starters ||
                  updatedItem.course == CourseType.drinks)) {
            updatedItem = updatedItem.copyWith(
              kdsStatus: KdsStatus.fired,
              firedAt: Optional(DateTime.now()),
            );
            autoFiredItems.add(updatedItem);
          }

          return updatedItem;
        }),
      );

      // Merge into an existing pending order for the same table if one exists
      Order? existingOrder;
      if (state.selectedTableId != null) {
        final orders = await _databaseService.getOrders(state.hotelId);
        final matchingOrders = orders.where(
          (o) =>
              o.tableId == tableId &&
              o.paymentStatus == PaymentStatus.pending &&
              o.status != OrderStatus.cancelled,
        );
        if (matchingOrders.isNotEmpty) {
          existingOrder = matchingOrders.first;
        }
      }

      late final String placedOrderId;
      if (existingOrder != null) {
        placedOrderId = existingOrder.id;
        final mergedOrder = existingOrder.copyWith(
          items: [...existingOrder.items, ...processedItems],
          status: OrderStatus.cooking,
          updatedAt: DateTime.now(),
        );
        await _databaseService.saveOrder(mergedOrder);
      } else {
        placedOrderId = 'order_${DateTime.now().millisecondsSinceEpoch}';
        final order = Order(
          id: placedOrderId,
          hotelId: state.hotelId,
          tableId: tableId,
          tableNumber: tableNumber,
          items: processedItems,
          status: OrderStatus.pending,
          openedAt: DateTime.now(),
          paxCount: state.paxCount,
          priority: OrderPriority.normal,
          orderNotes: null,
          waiterName: null,
          bookingId: null,
          roomId: null,
          guestName: null,
          customerId: null,
          phone: null,
          paymentMethod: null,
          paymentStatus: PaymentStatus.pending,
          appliedOfferId: null,
          appliedOfferName: null,
          createdBy: 'customer',
          createdOn: DateTime.now(),
          updatedBy: 'customer',
          updatedOn: DateTime.now(),
          isDeleted: false,
        );

        await _databaseService.saveOrder(order);

        if (state.selectedTableId != null) {
          await _databaseService.updateTableStatus(
            state.hotelId,
            state.selectedTableId!,
            TableStatus.occupied,
          );
        }
      }

      if (autoFiredItems.isNotEmpty && _stockManagerService != null) {
        await _stockManagerService.deductStockForItems(
          state.hotelId,
          autoFiredItems,
        );
      }

      _lastCartSignature = signature;
      _lastSubmitAt = DateTime.now();

      emit(state.copyWith(
        status: CustomerOrderStatus.success,
        placedOrderId: placedOrderId,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: CustomerOrderStatus.error,
        errorMessage: e.toString(),
      ));
    } finally {
      _isSubmitting = false;
    }
  }

  List<MenuItem> _getFilteredList(
    List<MenuItem> items,
    String query,
    MenuCategory? category,
  ) {
    return items.where((item) {
      final matchesSearch =
          item.name.toLowerCase().contains(query.toLowerCase()) ||
          item.description.toLowerCase().contains(query.toLowerCase());
      final matchesCategory = category == null || item.category == category;
      return matchesSearch && matchesCategory;
    }).toList();
  }
}