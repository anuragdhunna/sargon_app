import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_manager/core/models/models.dart';
import 'package:hotel_manager/core/services/database_service.dart';
import 'package:hotel_manager/features/inventory/logic/stock_manager_service.dart';
import 'package:hotel_manager/features/offers/domain/repositories/offer_repository.dart';
import 'package:hotel_manager/features/orders/logic/order_cubit.dart';
import 'package:mocktail/mocktail.dart';

class MockDatabaseService extends Mock implements DatabaseService {}

class MockOfferRepository extends Mock implements OfferRepository {}

class MockStockManagerService extends Mock implements StockManagerService {}

class FakeOrder extends Fake implements Order {}

void main() {
  late MockDatabaseService mockDatabase;
  late MockOfferRepository mockOfferRepo;
  late MockStockManagerService mockStockManager;

  setUpAll(() {
    registerFallbackValue(FakeOrder());
  });

  setUp(() {
    mockDatabase = MockDatabaseService();
    mockOfferRepo = MockOfferRepository();
    mockStockManager = MockStockManagerService();
    when(() => mockDatabase.saveOrder(any())).thenAnswer((_) async {});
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
}
