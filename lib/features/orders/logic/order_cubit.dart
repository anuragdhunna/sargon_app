import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../core/models/models.dart';
import '../../../core/services/audit_service.dart';
import '../../../core/services/database_service.dart';
import '../../offers/domain/repositories/offer_repository.dart';
import '../../offers/logic/happy_hour_service.dart';
import '../../inventory/logic/stock_manager_service.dart';

// States
abstract class OrderState extends Equatable {
  const OrderState();
  @override
  List<Object?> get props => [];
}

class OrderInitial extends OrderState {}

class OrderLoading extends OrderState {}

class OrderLoaded extends OrderState {
  final List<Order> orders;
  const OrderLoaded(this.orders);
  @override
  List<Object?> get props => [orders];
}

class OrderError extends OrderState {
  final String message;
  const OrderError(this.message);
  @override
  List<Object?> get props => [message];
}

// Cubit
class OrderCubit extends Cubit<OrderState> {
  final DatabaseService _databaseService;
  final OfferRepository _offerRepository;
  final StockManagerService _stockManagerService;
  StreamSubscription? _ordersSubscription;
  List<HappyHour> _happyHours = [];
  StreamSubscription? _hhSubscription;

  OrderCubit({
    required DatabaseService databaseService,
    required OfferRepository offerRepository,
    required StockManagerService stockManagerService,
  }) : _databaseService = databaseService,
       _offerRepository = offerRepository,
       _stockManagerService = stockManagerService,
       super(OrderInitial());

  void loadOrders(String hotelId) {
    emit(OrderLoading());
    _ordersSubscription?.cancel();
    _ordersSubscription = _databaseService
        .streamOrders(hotelId)
        .listen(
          (orders) {
            emit(OrderLoaded(orders));
          },
          onError: (error) {
            emit(OrderError(error.toString()));
          },
        );

    _hhSubscription?.cancel();
    _hhSubscription = _offerRepository.watchHappyHours(hotelId).listen((hh) {
      _happyHours = hh;
    });
  }

  void loadOrderHistory(String hotelId) {
    emit(OrderLoading());
    _ordersSubscription?.cancel();
    _ordersSubscription = _databaseService
        .streamAllOrders(hotelId)
        .listen(
          (orders) {
            emit(OrderLoaded(orders));
          },
          onError: (error) {
            emit(OrderError(error.toString()));
          },
        );
  }

  Future<void> addOrder(Order order) async {
    final currentState = state;

    // Auto-fire starters and drinks for new items + Apply Happy Hour
    final processedItems = await Future.wait(
      order.items.map((item) async {
        var updatedItem = item;

        // Happy Hour Check
        if (item.discountAmount == 0 && !item.isComplimentary) {
          final menuItem = await _databaseService.getMenuItem(
            order.hotelId,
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

        if (updatedItem.kdsStatus == KdsStatus.pending &&
            (updatedItem.course == CourseType.starters ||
                updatedItem.course == CourseType.drinks)) {
          updatedItem = updatedItem.copyWith(
            kdsStatus: KdsStatus.fired,
            firedAt: Optional(DateTime.now()),
          );
        }
        return updatedItem;
      }),
    );

    final orderToSave = order.copyWith(items: processedItems);
    final autoFiredItems = <OrderItem>[];
    for (var i = 0; i < order.items.length; i++) {
      if (order.items[i].kdsStatus == KdsStatus.pending &&
          processedItems[i].kdsStatus == KdsStatus.fired) {
        autoFiredItems.add(processedItems[i]);
      }
    }

    if (currentState is OrderLoaded) {
      // Find an active order to merge into (any order that is not served or cancelled)
      final existingOrderIndex = currentState.orders.indexWhere(
        (o) =>
            o.tableId == orderToSave.tableId &&
            o.paymentStatus == PaymentStatus.pending &&
            o.status != OrderStatus.cancelled,
      );

      if (existingOrderIndex != -1) {
        final existingOrder = currentState.orders[existingOrderIndex];
        final mergedItems = [...existingOrder.items, ...orderToSave.items];

        String? combinedNotes;
        if (existingOrder.orderNotes != null &&
            orderToSave.orderNotes != null) {
          combinedNotes =
              '${existingOrder.orderNotes}; ${orderToSave.orderNotes}';
        } else {
          combinedNotes = orderToSave.orderNotes ?? existingOrder.orderNotes;
        }

        final mergedOrder = existingOrder.copyWith(
          items: mergedItems,
          orderNotes: Optional(combinedNotes),
          updatedAt: DateTime.now(),
          status: OrderStatus.cooking, // Items added, move to cooking
        );

        await _databaseService.saveOrder(mergedOrder);
      } else {
        await _databaseService.saveOrder(orderToSave);
        await _databaseService.updateTableStatus(
          orderToSave.hotelId,
          orderToSave.tableId,
          TableStatus.occupied,
        );
      }
    } else {
      await _databaseService.saveOrder(orderToSave);
      await _databaseService.updateTableStatus(
        orderToSave.hotelId,
        orderToSave.tableId,
        TableStatus.occupied,
      );
    }

    if (autoFiredItems.isNotEmpty) {
      await _stockManagerService.deductStockForItems(
        orderToSave.hotelId,
        autoFiredItems,
      );
    }

    final orderPhone = orderToSave.phone ?? '';
    if (orderPhone.trim().isNotEmpty) {
      await _upsertCustomerByPhone(
        hotelId: orderToSave.hotelId,
        name: orderToSave.guestName ?? '',
        phone: orderPhone,
      );
    }
  }

  Future<void> _upsertCustomerByPhone({
    required String hotelId,
    required String name,
    required String phone,
  }) async {
    final normalized = phone.replaceAll(RegExp(r'\D'), '');
    if (hotelId.isEmpty || normalized.isEmpty) return;
    try {
      final col = FirebaseFirestore.instance
          .collection('hotels')
          .doc(hotelId)
          .collection('customers');
      final snap = await col.get();
      final exists = snap.docs.any((doc) {
        final existing = (doc.data()['phone']?.toString() ?? '').replaceAll(
          RegExp(r'\D'),
          '',
        );
        return existing.isNotEmpty && existing == normalized;
      });
      if (exists) return;

      final ref = col.doc();
      final now = DateTime.now();
      final trimmedName = name.trim();
      final customer = Customer(
        id: ref.id,
        hotelId: hotelId,
        name: trimmedName.isEmpty ? 'Guest' : trimmedName,
        phone: normalized,
        lastVisit: now,
        totalBookings: 1,
        totalSpent: 0.0,
        createdOn: now,
        updatedOn: now,
        isDeleted: false,
      );
      await ref.set(customer.toJson());
    } catch (_) {
      // Best-effort CRM sync: never fail order placement.
    }
  }

  /// Fire a specific course to the KDS
  Future<void> fireCourse(String orderId, CourseType course) =>
      fireCourses(orderId, {course});

  /// Atomically fire one or more courses to the KDS in a single write
  Future<void> fireCourses(String orderId, Set<CourseType> courses) async {
    final currentState = state;
    if (currentState is! OrderLoaded || courses.isEmpty) return;

    final order = currentState.orders.firstWhere((o) => o.id == orderId);
    final firedAt = DateTime.now();
    final itemsToDeduct = <OrderItem>[];

    final updatedItems = order.items.map((item) {
      if (courses.contains(item.course) &&
          item.kdsStatus == KdsStatus.pending) {
        itemsToDeduct.add(item);
        return item.copyWith(
          kdsStatus: KdsStatus.fired,
          firedAt: Optional(firedAt),
        );
      }
      return item;
    }).toList();

    if (itemsToDeduct.isEmpty) return;

    await _databaseService.saveOrder(
      order.copyWith(
        items: updatedItems,
        status: OrderStatus.cooking,
        updatedAt: firedAt,
      ),
    );

    await _stockManagerService.deductStockForItems(
      order.hotelId,
      itemsToDeduct,
    );
  }

  /// Update individual item status in KDS
  Future<void> updateItemKdsStatus(
    String orderId,
    String itemId,
    KdsStatus newStatus,
  ) => batchUpdateItemKdsStatus(orderId, [itemId], newStatus);

  /// Atomically update multiple item statuses in KDS in a single write
  Future<void> batchUpdateItemKdsStatus(
    String orderId,
    List<String> itemIds,
    KdsStatus newStatus,
  ) async {
    final currentState = state;
    if (currentState is! OrderLoaded || itemIds.isEmpty) return;

    final idSet = itemIds.toSet();
    final order = currentState.orders.firstWhere((o) => o.id == orderId);
    final updatedItems = order.items.map((item) {
      if (idSet.contains(item.id)) {
        return item.copyWith(kdsStatus: newStatus);
      }
      return item;
    }).toList();

    final newOrderStatus = _deriveOrderStatus(updatedItems, order.status);

    await _databaseService.saveOrder(
      order.copyWith(
        items: updatedItems,
        status: newOrderStatus,
        updatedAt: DateTime.now(),
      ),
    );
  }

  OrderStatus _deriveOrderStatus(
    List<OrderItem> updatedItems,
    OrderStatus fallback,
  ) {
    final allCancelled =
        updatedItems.isNotEmpty &&
        updatedItems.every((i) => i.kdsStatus == KdsStatus.cancelled);
    if (allCancelled) return OrderStatus.cancelled;

    final allServed = updatedItems.every(
      (i) =>
          i.kdsStatus == KdsStatus.served || i.kdsStatus == KdsStatus.cancelled,
    );
    final allReady = updatedItems.every(
      (i) =>
          i.kdsStatus == KdsStatus.ready ||
          i.kdsStatus == KdsStatus.served ||
          i.kdsStatus == KdsStatus.cancelled,
    );
    final anyPreparing = updatedItems.any(
      (i) =>
          i.kdsStatus == KdsStatus.preparing || i.kdsStatus == KdsStatus.fired,
    );

    if (allServed) return OrderStatus.served;
    if (allReady) return OrderStatus.ready;
    if (anyPreparing) return OrderStatus.cooking;
    return fallback;
  }

  Future<void> updateStatus(String orderId, OrderStatus newStatus) async {
    final currentState = state;
    if (currentState is OrderLoaded) {
      currentState.orders.firstWhere((o) => o.id == orderId);
      final order = currentState.orders.firstWhere((o) => o.id == orderId);
      await _databaseService.updateOrderStatus(
        order.hotelId,
        orderId,
        newStatus,
      );

      // Auto table transitions
      if (newStatus == OrderStatus.served) {
        // Still occupied
      } else if (newStatus == OrderStatus.cancelled) {
        // Maybe available if no other orders? For now keep occupied if table link exists
      }
    }
  }

  /// Finalize bill and update table status
  Future<void> generateBill(Order order) async {
    await _databaseService.saveOrder(
      order.copyWith(status: OrderStatus.served),
    ); // Ensure it's marked served
    await _databaseService.updateTableStatus(
      order.hotelId,
      order.tableId,
      TableStatus.billed,
    );
  }

  /// Complete payment and move table to cleaning
  Future<void> completePayment(Order order, PaymentMethod method) async {
    await _databaseService.saveOrder(
      order.copyWith(paymentStatus: PaymentStatus.paid, paymentMethod: method),
    );
    await _databaseService.updateTableStatus(
      order.hotelId,
      order.tableId,
      TableStatus.cleaning,
    );
  }

  /// Cancel an entire order
  Future<void> cancelOrder(String orderId) async {
    final currentState = state;
    if (currentState is! OrderLoaded) return;

    final order = currentState.orders.firstWhere((o) => o.id == orderId);

    // Mark all items as cancelled
    final cancelledItems = order.items.map((item) {
      return item.copyWith(kdsStatus: KdsStatus.cancelled);
    }).toList();

    await _databaseService.saveOrder(
      order.copyWith(
        items: cancelledItems,
        status: OrderStatus.cancelled,
        updatedAt: DateTime.now(),
      ),
    );

    // If this was the only active order for the table, mark table as available
    final remainingOrders = currentState.orders
        .where(
          (o) =>
              o.tableId == order.tableId &&
              o.id != orderId &&
              o.status != OrderStatus.cancelled &&
              o.status != OrderStatus.served,
        )
        .toList();

    if (remainingOrders.isEmpty) {
      await _databaseService.updateTableStatus(
        order.hotelId,
        order.tableId,
        TableStatus.available,
      );
    }
  }

  /// Safely cancel/remove an item from an order without deleting the order
  /// or losing audit trail. Preserves original item/price/quantity and appends
  /// the removal reason to item notes.
  Future<void> removeItemFromOrder(
    String orderId,
    String itemId, {
    String reason = 'Removed by staff',
    String performedBy = 'staff',
  }) async {
    final currentState = state;
    if (currentState is! OrderLoaded) return;

    final orderIndex = currentState.orders.indexWhere((o) => o.id == orderId);
    if (orderIndex == -1) return;
    final order = currentState.orders[orderIndex];

    final itemIndex = order.items.indexWhere((i) => i.id == itemId);
    if (itemIndex == -1) return;
    final targetItem = order.items[itemIndex];
    if (targetItem.kdsStatus == KdsStatus.cancelled) return;

    final cleanReason = reason.trim().isEmpty
        ? 'Removed by staff'
        : reason.trim();
    final tag = '[REMOVED: $cleanReason]';
    final updatedNotes =
        (targetItem.notes == null || targetItem.notes!.trim().isEmpty)
        ? tag
        : '${targetItem.notes!.trim()} $tag';

    final updatedItems = order.items.map((item) {
      if (item.id == itemId) {
        return item.copyWith(
          kdsStatus: KdsStatus.cancelled,
          notes: Optional(updatedNotes),
        );
      }
      return item;
    }).toList();

    final newOrderStatus = _deriveOrderStatus(updatedItems, order.status);

    await _databaseService.saveOrder(
      order.copyWith(
        items: updatedItems,
        status: newOrderStatus,
        updatedAt: DateTime.now(),
      ),
    );

    // Revert stock only for previously deducted/fired items (not cooked/served)
    if (targetItem.kdsStatus == KdsStatus.fired) {
      await _stockManagerService.revertStockForItems(order.hotelId, [
        targetItem,
      ]);
    }

    // If order became cancelled, free table only if no other active orders remain
    if (newOrderStatus == OrderStatus.cancelled) {
      final remainingOrders = currentState.orders
          .where(
            (o) =>
                o.tableId == order.tableId &&
                o.id != orderId &&
                o.status != OrderStatus.cancelled &&
                o.status != OrderStatus.served,
          )
          .toList();
      if (remainingOrders.isEmpty) {
        await _databaseService.updateTableStatus(
          order.hotelId,
          order.tableId,
          TableStatus.available,
        );
      }
    }

    await AuditService().log(
      hotelId: order.hotelId,
      performedBy: performedBy,
      action: AuditAction.update,
      entity: 'order',
      entityId: orderId,
      description:
          'Removed item "${targetItem.name}" (x${targetItem.quantity}) on order $orderId: $cleanReason',
      metadata: {
        'action': 'ITEM_REMOVED',
        'orderId': orderId,
        'itemId': itemId,
        'itemName': targetItem.name,
        'quantity': targetItem.quantity,
        'price': targetItem.price,
        'previousKdsStatus': targetItem.kdsStatus.name,
        'reason': cleanReason,
        'orderCancelled': newOrderStatus == OrderStatus.cancelled,
      },
    );
  }

  /// Apply An Offer to an entire order
  Future<void> applyOfferToOrder(String orderId, Offer offer) async {
    final currentState = state;
    if (currentState is! OrderLoaded) return;

    final order = currentState.orders.firstWhere((o) => o.id == orderId);

    // Apply offer logic
    final updatedItems = order.items.map((item) {
      double discountAmount = 0.0;

      // Correct base price calculation (including options)
      double itemPriceWithPriv =
          item.price + (item.options?.fold(0.0, (s, o) => s! + o.price) ?? 0.0);
      double totalItemBasePrice = itemPriceWithPriv * item.quantity;

      // Check if offer is applicable to this item
      bool isApplicable = false;
      if (offer.offerType == OfferType.bill) {
        isApplicable = true;
      } else if (offer.offerType == OfferType.item) {
        isApplicable = offer.applicableItemIds.contains(item.menuItemId);
      } else if (offer.offerType == OfferType.category) {
        isApplicable =
            item.categoryId != null &&
            offer.applicableCategoryIds.contains(item.categoryId);
      }

      if (isApplicable) {
        if (offer.discountType == DiscountType.percent) {
          discountAmount = totalItemBasePrice * (offer.discountValue / 100);
        } else {
          discountAmount = offer.discountValue / order.items.length;
        }

        // Cap discount
        if (discountAmount > offer.maxDiscountAmount) {
          discountAmount = offer.maxDiscountAmount;
        }

        return item.copyWith(
          discountAmount: discountAmount,
          discountType: Optional(offer.discountType),
        );
      }
      return item;
    }).toList();

    await _databaseService.saveOrder(
      order.copyWith(
        items: updatedItems,
        appliedOfferId: Optional(offer.id),
        appliedOfferName: Optional(offer.name),
        updatedAt: DateTime.now(),
      ),
    );
  }

  /// Remove an applied offer from an order
  Future<void> removeOfferFromOrder(String orderId) async {
    final currentState = state;
    if (currentState is! OrderLoaded) return;

    final order = currentState.orders.firstWhere((o) => o.id == orderId);

    // Reset all item discounts
    final resetItems = order.items.map((item) {
      return item.copyWith(
        discountAmount: 0.0,
        discountType: const Optional(null),
      );
    }).toList();

    await _databaseService.saveOrder(
      order.copyWith(
        items: resetItems,
        appliedOfferId: const Optional(null),
        appliedOfferName: const Optional(null),
        updatedAt: DateTime.now(),
      ),
    );
  }

  /// Transfer all active unpaid, non-cancelled orders from one table to another.
  /// Preserves every item's KDS status, original timestamps, and pricing.
  Future<void> transferOrdersToTable({
    required String hotelId,
    required String fromTableId,
    required String toTableId,
    required String toTableCode,
    required String performedBy,
    bool markOldCleaning = true,
  }) async {
    final currentState = state;
    if (currentState is! OrderLoaded || fromTableId == toTableId) return;

    final ordersToMove = currentState.orders
        .where(
          (o) =>
              o.tableId == fromTableId &&
              o.paymentStatus != PaymentStatus.paid &&
              o.status != OrderStatus.cancelled,
        )
        .toList();

    if (ordersToMove.isEmpty) return;

    final now = DateTime.now();
    for (final order in ordersToMove) {
      final movedOrder = Order(
        id: order.id,
        hotelId: order.hotelId,
        tableId: toTableId,
        tableNumber: toTableCode,
        items: order.items,
        status: order.status,
        openedAt: order.openedAt,
        paxCount: order.paxCount,
        priority: order.priority,
        orderNotes: order.orderNotes,
        waiterName: order.waiterName,
        bookingId: order.bookingId,
        roomId: order.roomId,
        guestName: order.guestName,
        customerId: order.customerId,
        phone: order.phone,
        paymentMethod: order.paymentMethod,
        paymentStatus: order.paymentStatus,
        appliedOfferId: order.appliedOfferId,
        appliedOfferName: order.appliedOfferName,
        createdBy: order.createdBy,
        createdOn: order.createdOn,
        updatedBy: performedBy,
        updatedOn: now,
        isDeleted: order.isDeleted,
      );
      await _databaseService.saveOrder(movedOrder);
    }

    await _databaseService.updateTableStatus(
      hotelId,
      toTableId,
      TableStatus.occupied,
    );
    await _databaseService.updateTableStatus(
      hotelId,
      fromTableId,
      markOldCleaning ? TableStatus.cleaning : TableStatus.available,
    );

    await AuditService().log(
      hotelId: hotelId,
      performedBy: performedBy,
      action: AuditAction.statusChange,
      entity: 'order',
      entityId: toTableId,
      description:
          'Transferred ${ordersToMove.length} order(s) from $fromTableId to $toTableCode',
      metadata: {
        'action': 'TABLE_TRANSFER',
        'fromTableId': fromTableId,
        'toTableId': toTableId,
        'toTableCode': toTableCode,
        'orderIds': ordersToMove.map((o) => o.id).toList(),
        'markOldCleaning': markOldCleaning,
      },
    );
  }

  /// Cancel a single KOT item without deleting it from the order.
  /// Reverts stock only if the item is still in [KdsStatus.fired].
  Future<void> cancelOrderItem({
    required String orderId,
    required String itemId,
    required String reason,
    required String performedBy,
  }) async {
    final currentState = state;
    if (currentState is! OrderLoaded) return;

    final orderIndex = currentState.orders.indexWhere((o) => o.id == orderId);
    if (orderIndex == -1) return;
    final order = currentState.orders[orderIndex];

    final itemIndex = order.items.indexWhere((i) => i.id == itemId);
    if (itemIndex == -1) return;
    final targetItem = order.items[itemIndex];
    if (targetItem.kdsStatus == KdsStatus.cancelled) return;

    final tag = '[CANCELLED: $reason]';
    final updatedNotes =
        (targetItem.notes == null || targetItem.notes!.trim().isEmpty)
        ? tag
        : '${targetItem.notes!.trim()} $tag';

    final updatedItems = order.items.map((item) {
      if (item.id == itemId) {
        return item.copyWith(
          kdsStatus: KdsStatus.cancelled,
          notes: Optional(updatedNotes),
        );
      }
      return item;
    }).toList();

    final newOrderStatus = _deriveOrderStatus(updatedItems, order.status);

    await _databaseService.saveOrder(
      order.copyWith(
        items: updatedItems,
        status: newOrderStatus,
        updatedAt: DateTime.now(),
      ),
    );

    if (targetItem.kdsStatus == KdsStatus.fired) {
      await _stockManagerService.revertStockForItems(order.hotelId, [
        targetItem,
      ]);
    }

    await AuditService().log(
      hotelId: order.hotelId,
      performedBy: performedBy,
      action: AuditAction.update,
      entity: 'order',
      entityId: orderId,
      description:
          'Cancelled item "${targetItem.name}" on order $orderId: $reason',
      metadata: {
        'action': 'ITEM_CANCELLED',
        'orderId': orderId,
        'itemId': itemId,
        'itemName': targetItem.name,
        'previousKdsStatus': targetItem.kdsStatus.name,
        'reason': reason,
      },
    );
  }

  /// Append a modified cooking instruction without losing the original note.
  Future<void> modifyOrderItemNotes({
    required String orderId,
    required String itemId,
    required String newNotes,
    required String performedBy,
  }) async {
    final currentState = state;
    final trimmed = newNotes.trim();
    if (currentState is! OrderLoaded || trimmed.isEmpty) return;

    final orderIndex = currentState.orders.indexWhere((o) => o.id == orderId);
    if (orderIndex == -1) return;
    final order = currentState.orders[orderIndex];

    final itemIndex = order.items.indexWhere((i) => i.id == itemId);
    if (itemIndex == -1) return;
    final orig = order.items[itemIndex];

    final old = orig.notes?.trim() ?? '';
    final updatedNotes = old.isEmpty
        ? '[MODIFIED: $trimmed]'
        : '$old | [MODIFIED: $trimmed]';

    final updatedItems = order.items.map((item) {
      if (item.id == itemId) {
        return item.copyWith(notes: Optional(updatedNotes));
      }
      return item;
    }).toList();

    await _databaseService.saveOrder(
      order.copyWith(items: updatedItems, updatedAt: DateTime.now()),
    );

    await AuditService().log(
      hotelId: order.hotelId,
      performedBy: performedBy,
      action: AuditAction.update,
      entity: 'order',
      entityId: orderId,
      description: 'Modified notes for "${orig.name}" on order $orderId: $trimmed',
      previousData: {'notes': orig.notes},
      newData: {
        'action': 'ITEM_MODIFIED',
        'orderId': orderId,
        'itemId': itemId,
        'itemName': orig.name,
        'notes': updatedNotes,
      },
    );
  }

  /// Request a non-chargeable remake for a KOT item and fire it immediately.
  Future<void> remakeOrderItem({
    required String orderId,
    required String itemId,
    required String reason,
    required String performedBy,
  }) async {
    final currentState = state;
    final trimmed = reason.trim();
    if (currentState is! OrderLoaded || trimmed.isEmpty) return;

    final orderIndex = currentState.orders.indexWhere((o) => o.id == orderId);
    if (orderIndex == -1) return;
    final order = currentState.orders[orderIndex];

    final itemIndex = order.items.indexWhere((i) => i.id == itemId);
    if (itemIndex == -1) return;
    final orig = order.items[itemIndex];

    final old = orig.notes?.trim() ?? '';
    final updatedOrigNotes = old.isEmpty
        ? '[REMAKE_REQ: $trimmed]'
        : '$old | [REMAKE_REQ: $trimmed]';
    final now = DateTime.now();

    final remakeItem = OrderItem(
      id: '${orig.id}_remake_${now.microsecondsSinceEpoch}',
      menuItemId: orig.menuItemId,
      categoryId: orig.categoryId,
      name: orig.name,
      price: 0,
      quantity: orig.quantity,
      options: orig.options,
      kdsStatus: KdsStatus.fired,
      firedAt: now,
      course: orig.course,
      expectedPrepTimeMinutes: orig.expectedPrepTimeMinutes,
      isComplimentary: true,
      notes: '[REMAKE of ${orig.name}: $trimmed]',
    );

    final updatedItems = [
      ...order.items.map((item) {
        if (item.id == itemId) {
          return item.copyWith(notes: Optional(updatedOrigNotes));
        }
        return item;
      }),
      remakeItem,
    ];

    await _databaseService.saveOrder(
      order.copyWith(
        items: updatedItems,
        status: _deriveOrderStatus(updatedItems, order.status),
        updatedAt: now,
      ),
    );

    await AuditService().log(
      hotelId: order.hotelId,
      performedBy: performedBy,
      action: AuditAction.update,
      entity: 'order',
      entityId: orderId,
      description: 'Requested remake for "${orig.name}" on order $orderId: $trimmed',
      newData: {
        'action': 'ITEM_REMAKE',
        'orderId': orderId,
        'originalItemId': itemId,
        'remakeItemId': remakeItem.id,
        'itemName': orig.name,
        'reason': trimmed,
      },
    );
  }

  /// Update guest count (pax) on an order, clamped to at least 1.
  Future<void> updateOrderPax(
    String orderId,
    int newPax, {
    String? performedBy,
  }) async {
    final currentState = state;
    if (currentState is! OrderLoaded) return;

    final orderIndex = currentState.orders.indexWhere((o) => o.id == orderId);
    if (orderIndex == -1) return;
    final order = currentState.orders[orderIndex];
    final clampedPax = newPax < 1 ? 1 : newPax;
    if (order.paxCount == clampedPax) return;

    await _databaseService.saveOrder(
      order.copyWith(paxCount: clampedPax, updatedAt: DateTime.now()),
    );

    await AuditService().log(
      hotelId: order.hotelId,
      performedBy: performedBy,
      action: AuditAction.update,
      entity: 'order',
      entityId: orderId,
      description:
          'Updated pax for order $orderId from ${order.paxCount} to $clampedPax',
      previousData: {'paxCount': order.paxCount},
      newData: {'action': 'PAX_UPDATED', 'paxCount': clampedPax},
    );
  }

  List<Order> getOrdersForTable(String tableId) {
    final currentState = state;
    if (currentState is OrderLoaded) {
      return currentState.orders
          .where((order) => order.tableId == tableId)
          .toList();
    }
    return [];
  }

  @override
  Future<void> close() {
    _ordersSubscription?.cancel();
    _hhSubscription?.cancel();
    return super.close();
  }
}
