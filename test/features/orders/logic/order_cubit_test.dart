import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/core/services/audit_service.dart';
import 'package:hotel_manager/core/services/database_service.dart';
import 'package:hotel_manager/features/inventory/logic/stock_manager_service.dart';
import 'package:hotel_manager/features/offers/domain/repositories/offer_repository.dart';
import 'package:hotel_manager/features/orders/logic/order_cubit.dart';
import 'package:mocktail/mocktail.dart';

class MockDatabaseService extends Mock implements DatabaseService {}

class MockOfferRepository extends Mock implements OfferRepository {}

class MockStockManagerService extends Mock implements StockManagerService {}

class FakeOrder extends Fake implements Order {}

class FakeAuditLog extends Fake implements AuditLog {}

void main() {
  late MockDatabaseService mockDatabase;
  late MockOfferRepository mockOfferRepo;
  late MockStockManagerService mockStockManager;

  setUpAll(() {
    registerFallbackValue(FakeOrder());
    registerFallbackValue(FakeAuditLog());
    registerFallbackValue(TableStatus.available);
  });

  setUp(() {
    mockDatabase = MockDatabaseService();
    mockOfferRepo = MockOfferRepository();
    mockStockManager = MockStockManagerService();
    AuditService.init(mockDatabase);
    when(() => mockDatabase.saveOrder(any())).thenAnswer((_) async {});
    when(() => mockDatabase.saveAuditLog(any())).thenAnswer((_) async {});
    when(
      () => mockDatabase.updateTableStatus(any(), any(), any()),
    ).thenAnswer((_) async {});
    when(
      () => mockStockManager.revertStockForItems(any(), any()),
    ).thenAnswer((_) async {});
  });

  test('batchUpdateItemKdsStatus updates multiple items in a single saveOrder call', () async {
    final cubit = OrderCubit(
      databaseService: mockDatabase,
      offerRepository: mockOfferRepo,
      stockManagerService: mockStockManager,
    );

    final order = Order(
      id: 'order_1',
      hotelId: 'hotel_1',
      tableId: 'table_1',
      tableNumber: 'T1',
      status: OrderStatus.cooking,
      items: const [
        OrderItem(
          id: 'item_1',
          menuItemId: 'm1',
          name: 'Soup',
          price: 120,
          quantity: 1,
          kdsStatus: KdsStatus.preparing,
        ),
        OrderItem(
          id: 'item_2',
          menuItemId: 'm2',
          name: 'Salad',
          price: 150,
          quantity: 1,
          kdsStatus: KdsStatus.preparing,
        ),
      ],
    );

    cubit.emit(OrderLoaded([order]));

    await cubit.batchUpdateItemKdsStatus(
      'order_1',
      ['item_1', 'item_2'],
      KdsStatus.ready,
    );

    final captured = verify(() => mockDatabase.saveOrder(captureAny())).captured;
    expect(captured, hasLength(1));
    final saved = captured.single as Order;
    expect(
      saved.items.every((i) => i.kdsStatus == KdsStatus.ready),
      isTrue,
    );
    expect(saved.status, equals(OrderStatus.ready));

    await cubit.close();
  });

  test('cancelOrderItem marks fired item cancelled without deleting and appends reason', () async {
    final cubit = OrderCubit(
      databaseService: mockDatabase,
      offerRepository: mockOfferRepo,
      stockManagerService: mockStockManager,
    );

    final order = Order(
      id: 'order_2',
      hotelId: 'hotel_1',
      tableId: 'table_1',
      tableNumber: 'T1',
      status: OrderStatus.cooking,
      items: const [
        OrderItem(
          id: 'item_fired',
          menuItemId: 'm1',
          name: 'Paneer Tikka',
          price: 250,
          quantity: 1,
          kdsStatus: KdsStatus.fired,
          notes: 'Less spicy',
        ),
        OrderItem(
          id: 'item_keep',
          menuItemId: 'm2',
          name: 'Naan',
          price: 60,
          quantity: 2,
          kdsStatus: KdsStatus.preparing,
        ),
      ],
    );

    cubit.emit(OrderLoaded([order]));

    await cubit.cancelOrderItem(
      orderId: 'order_2',
      itemId: 'item_fired',
      reason: 'Guest changed mind',
      performedBy: 'user_1',
    );

    final saved =
        verify(() => mockDatabase.saveOrder(captureAny())).captured.single
            as Order;
    expect(saved.items, hasLength(2));
    final cancelled = saved.items.firstWhere((i) => i.id == 'item_fired');
    expect(cancelled.kdsStatus, equals(KdsStatus.cancelled));
    expect(cancelled.notes, contains('[CANCELLED: Guest changed mind]'));
    expect(cancelled.notes, contains('Less spicy'));
    verify(
      () => mockStockManager.revertStockForItems('hotel_1', any()),
    ).called(1);
    verify(() => mockDatabase.saveAuditLog(any())).called(1);

    await cubit.close();
  });

  test('transferOrdersToTable moves active unpaid orders, preserves kdsStatus, updates tables, and logs audit', () async {
    final cubit = OrderCubit(
      databaseService: mockDatabase,
      offerRepository: mockOfferRepo,
      stockManagerService: mockStockManager,
    );

    final activeOrder = Order(
      id: 'order_3',
      hotelId: 'hotel_1',
      tableId: 'table_1',
      tableNumber: 'T1',
      status: OrderStatus.cooking,
      paymentStatus: PaymentStatus.pending,
      items: const [
        OrderItem(
          id: 'item_a',
          menuItemId: 'm1',
          name: 'Soup',
          price: 120,
          quantity: 1,
          kdsStatus: KdsStatus.ready,
        ),
        OrderItem(
          id: 'item_b',
          menuItemId: 'm2',
          name: 'Curry',
          price: 280,
          quantity: 1,
          kdsStatus: KdsStatus.preparing,
        ),
      ],
    );
    final paidOrder = Order(
      id: 'order_paid',
      hotelId: 'hotel_1',
      tableId: 'table_1',
      tableNumber: 'T1',
      status: OrderStatus.served,
      paymentStatus: PaymentStatus.paid,
      items: const [],
    );

    cubit.emit(OrderLoaded([activeOrder, paidOrder]));

    await cubit.transferOrdersToTable(
      hotelId: 'hotel_1',
      fromTableId: 'table_1',
      toTableId: 'table_2',
      toTableCode: 'T2',
      performedBy: 'user_1',
      markOldCleaning: true,
    );

    final captured = verify(() => mockDatabase.saveOrder(captureAny())).captured;
    expect(captured, hasLength(1));
    final moved = captured.single as Order;
    expect(moved.id, equals('order_3'));
    expect(moved.tableId, equals('table_2'));
    expect(moved.tableNumber, equals('T2'));
    expect(moved.items[0].kdsStatus, equals(KdsStatus.ready));
    expect(moved.items[1].kdsStatus, equals(KdsStatus.preparing));

    verify(
      () => mockDatabase.updateTableStatus(
        'hotel_1',
        'table_2',
        TableStatus.occupied,
      ),
    ).called(1);
    verify(
      () => mockDatabase.updateTableStatus(
        'hotel_1',
        'table_1',
        TableStatus.cleaning,
      ),
    ).called(1);

    final auditLog =
        verify(() => mockDatabase.saveAuditLog(captureAny())).captured.single
            as AuditLog;
    expect(auditLog.entity, equals('order'));
    expect(auditLog.newData?['action'], equals('TABLE_TRANSFER'));
    expect(auditLog.newData?['fromTableId'], equals('table_1'));
    expect(auditLog.newData?['toTableId'], equals('table_2'));

    await cubit.close();
  });

  test('modifyOrderItemNotes preserves existing note and writes ITEM_MODIFIED audit log', () async {
    final cubit = OrderCubit(
      databaseService: mockDatabase,
      offerRepository: mockOfferRepo,
      stockManagerService: mockStockManager,
    );

    final order = Order(
      id: 'order_mod',
      hotelId: 'hotel_1',
      tableId: 'table_1',
      tableNumber: 'T1',
      status: OrderStatus.cooking,
      items: const [
        OrderItem(
          id: 'item_mod',
          menuItemId: 'm1',
          name: 'Dal Makhani',
          price: 220,
          quantity: 1,
          kdsStatus: KdsStatus.preparing,
          notes: 'Less oil',
        ),
      ],
    );

    cubit.emit(OrderLoaded([order]));

    await cubit.modifyOrderItemNotes(
      orderId: 'order_mod',
      itemId: 'item_mod',
      newNotes: 'No cream',
      performedBy: 'user_1',
    );

    final saved =
        verify(() => mockDatabase.saveOrder(captureAny())).captured.single
            as Order;
    expect(
      saved.items.single.notes,
      equals('Less oil | [MODIFIED: No cream]'),
    );

    final auditLog =
        verify(() => mockDatabase.saveAuditLog(captureAny())).captured.single
            as AuditLog;
    expect(auditLog.action, equals(AuditAction.update));
    expect(auditLog.newData?['action'], equals('ITEM_MODIFIED'));
    expect(auditLog.previousData?['notes'], equals('Less oil'));

    await cubit.close();
  });

  test('remakeOrderItem tags original, appends free fired replacement, and writes ITEM_REMAKE audit log', () async {
    final cubit = OrderCubit(
      databaseService: mockDatabase,
      offerRepository: mockOfferRepo,
      stockManagerService: mockStockManager,
    );

    final order = Order(
      id: 'order_remake',
      hotelId: 'hotel_1',
      tableId: 'table_1',
      tableNumber: 'T1',
      status: OrderStatus.ready,
      items: const [
        OrderItem(
          id: 'item_orig',
          menuItemId: 'm1',
          name: 'Garlic Naan',
          price: 80,
          quantity: 2,
          kdsStatus: KdsStatus.ready,
          notes: 'Extra butter',
        ),
      ],
    );

    cubit.emit(OrderLoaded([order]));

    await cubit.remakeOrderItem(
      orderId: 'order_remake',
      itemId: 'item_orig',
      reason: 'Served cold',
      performedBy: 'user_1',
    );

    final saved =
        verify(() => mockDatabase.saveOrder(captureAny())).captured.single
            as Order;
    expect(saved.items, hasLength(2));
    expect(
      saved.items[0].notes,
      equals('Extra butter | [REMAKE_REQ: Served cold]'),
    );
    final remake = saved.items[1];
    expect(remake.price, equals(0));
    expect(remake.isComplimentary, isTrue);
    expect(remake.kdsStatus, equals(KdsStatus.fired));
    expect(remake.quantity, equals(2));
    expect(saved.status, equals(OrderStatus.cooking));

    final auditLog =
        verify(() => mockDatabase.saveAuditLog(captureAny())).captured.single
            as AuditLog;
    expect(auditLog.action, equals(AuditAction.update));
    expect(auditLog.newData?['action'], equals('ITEM_REMAKE'));
    expect(auditLog.newData?['originalItemId'], equals('item_orig'));
    expect(auditLog.newData?['remakeItemId'], equals(remake.id));

    await cubit.close();
  });
}
