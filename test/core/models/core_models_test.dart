import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_manager/core/models/models.dart';

void main() {
  final fixedTime = DateTime.utc(2026, 6, 15, 10, 30);

  group('Core models JSON round-trip', () {
    test('User round-trips through toJson/fromJson', () {
      final original = User(
        id: 'u_1',
        hotelId: 'hotel_a',
        email: 'ada@example.com',
        name: 'Ada Lovelace',
        phoneNumber: '+919999999999',
        role: UserRole.manager,
        status: UserStatus.active,
        hotelIds: const ['hotel_a', 'hotel_b'],
        avatarUrl: 'https://example.com/ada.png',
        paymentType: PaymentType.monthlySalary,
        monthlySalary: 45000,
        createdOn: fixedTime,
        updatedOn: fixedTime,
      );

      final restored = User.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.hotelId, original.hotelId);
      expect(restored.email, original.email);
      expect(restored.name, original.name);
      expect(restored.phoneNumber, original.phoneNumber);
      expect(restored.role, original.role);
      expect(restored.status, original.status);
      expect(restored.hotelIds, original.hotelIds);
      expect(restored.paymentType, original.paymentType);
      expect(restored.monthlySalary, original.monthlySalary);
    });

    test('User.fromJson defaults unknown role to safe non-privileged role', () {
      final user = User.fromJson({
        'id': 'u_unknown_role',
        'hotelId': 'hotel_a',
        'name': 'Guest User',
        'phoneNumber': '+910000000000',
        'role': 'nonexistent_role',
      });

      expect(user.role, UserRole.waiter);
      expect(
        user.role,
        isNot(anyOf(UserRole.superAdmin, UserRole.owner, UserRole.manager)),
      );
    });

    test('User.fromJson with missing hotelId does not default to persona_hotel', () {
      final user = User.fromJson({
        'id': 'u_no_hotel',
        'name': 'Tenantless User',
        'phoneNumber': '+910000000001',
        'role': 'waiter',
      });

      expect(user.hotelId, isNot('persona_hotel'));
    });

    test('OrderItem round-trips through toJson/fromJson', () {
      final original = OrderItem(
        id: 'oi_1',
        menuItemId: 'm_1',
        categoryId: 'mainCourse',
        name: 'Paneer Tikka',
        price: 320,
        quantity: 2,
        notes: 'Less spicy',
        options: const [
          OrderItemOption(id: 'opt_1', name: 'Extra Chutney', price: 30),
        ],
        kdsStatus: KdsStatus.preparing,
        firedAt: fixedTime,
        course: CourseType.starters,
        expectedPrepTimeMinutes: 12,
        discountAmount: 20,
        discountType: DiscountType.flat,
      );

      final restored = OrderItem.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.menuItemId, original.menuItemId);
      expect(restored.categoryId, original.categoryId);
      expect(restored.name, original.name);
      expect(restored.price, original.price);
      expect(restored.quantity, original.quantity);
      expect(restored.notes, original.notes);
      expect(restored.options, original.options);
      expect(restored.kdsStatus, original.kdsStatus);
      expect(restored.course, original.course);
      expect(restored.discountAmount, original.discountAmount);
      expect(restored.discountType, original.discountType);
    });

    test('Order round-trips through toJson/fromJson', () {
      final item = OrderItem(
        id: 'oi_1',
        menuItemId: 'm_1',
        name: 'Masala Dosa',
        price: 180,
        quantity: 1,
      );
      final original = Order(
        id: 'ord_1',
        hotelId: 'hotel_a',
        tableId: 'tbl_1',
        tableNumber: 'T-01',
        items: [item],
        status: OrderStatus.cooking,
        openedAt: fixedTime,
        paxCount: 3,
        priority: OrderPriority.vip,
        orderNotes: 'Birthday table',
        waiterName: 'Ravi',
        customerId: 'cust_1',
        guestName: 'Meera',
        phone: '+919876543210',
        paymentMethod: PaymentMethod.upi,
        paymentStatus: PaymentStatus.pending,
        appliedOfferId: 'off_1',
        appliedOfferName: 'Lunch 10%',
      );

      final restored = Order.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.hotelId, original.hotelId);
      expect(restored.tableId, original.tableId);
      expect(restored.tableNumber, original.tableNumber);
      expect(restored.items.length, 1);
      expect(restored.items.first.name, item.name);
      expect(restored.status, original.status);
      expect(restored.paxCount, original.paxCount);
      expect(restored.priority, original.priority);
      expect(restored.paymentMethod, original.paymentMethod);
      expect(restored.paymentStatus, original.paymentStatus);
      expect(restored.appliedOfferId, original.appliedOfferId);
    });

    test('Bill round-trips through toJson/fromJson', () {
      final original = Bill(
        id: 'bill_1',
        hotelId: 'hotel_a',
        tableId: 'tbl_1',
        roomId: 'room_101',
        bookingId: 'bk_1',
        orderIds: const ['ord_1'],
        subTotal: 1000,
        taxRuleId: 'tax_gst5',
        serviceChargeRuleId: 'sc_10',
        taxSummary: const BillTaxSummary(
          subTotal: 1000,
          serviceChargeAmount: 100,
          taxableAmount: 1100,
          cgstAmount: 27.5,
          sgstAmount: 27.5,
          igstAmount: 0,
          totalDiscountAmount: 0,
          totalTax: 55,
          grandTotal: 1155,
        ),
        paymentStatus: PaymentStatus.partiallyPaid,
        paymentMethod: PaymentMethod.card,
        openedAt: fixedTime,
        payments: [
          BillPayment(
            id: 'pay_1',
            amount: 500,
            method: PaymentMethod.card,
            timestamp: fixedTime,
            reference: 'TXN-123',
          ),
        ],
        customerId: 'cust_1',
        redeemedPoints: 50,
      );

      final restored = Bill.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.hotelId, original.hotelId);
      expect(restored.tableId, original.tableId);
      expect(restored.orderIds, original.orderIds);
      expect(restored.subTotal, original.subTotal);
      expect(restored.taxSummary, original.taxSummary);
      expect(restored.paymentStatus, original.paymentStatus);
      expect(restored.paymentMethod, original.paymentMethod);
      expect(restored.payments, original.payments);
      expect(restored.customerId, original.customerId);
      expect(restored.redeemedPoints, original.redeemedPoints);
    });

    test('TableEntity round-trips through toJson/fromJson', () {
      const original = TableEntity(
        id: 'tbl_1',
        hotelId: 'hotel_a',
        name: 'Window Table',
        tableCode: 'T-01',
        minCapacity: 2,
        maxCapacity: 4,
        joinableTableIds: ['tbl_2'],
        status: TableStatus.occupied,
        isBarTable: false,
        isActive: true,
        currentGroupId: 'grp_1',
      );

      final restored = TableEntity.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.hotelId, original.hotelId);
      expect(restored.name, original.name);
      expect(restored.tableCode, original.tableCode);
      expect(restored.minCapacity, original.minCapacity);
      expect(restored.maxCapacity, original.maxCapacity);
      expect(restored.joinableTableIds, original.joinableTableIds);
      expect(restored.status, original.status);
      expect(restored.currentGroupId, original.currentGroupId);
    });

    test('Room round-trips through toJson/fromJson', () {
      const original = Room(
        id: 'room_101',
        hotelId: 'hotel_a',
        roomNumber: '101',
        type: RoomType.deluxe,
        status: RoomStatus.available,
        pricePerNight: 3500,
        floor: 1,
        capacity: 2,
        amenities: ['WiFi', 'AC'],
      );

      final restored = Room.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.hotelId, original.hotelId);
      expect(restored.roomNumber, original.roomNumber);
      expect(restored.type, original.type);
      expect(restored.status, original.status);
      expect(restored.pricePerNight, original.pricePerNight);
      expect(restored.floor, original.floor);
      expect(restored.capacity, original.capacity);
      expect(restored.amenities, original.amenities);
    });

    test('Offer round-trips through toJson/fromJson', () {
      final original = Offer(
        id: 'off_1',
        hotelId: 'hotel_a',
        name: 'Weekend 15%',
        offerType: OfferType.bill,
        discountType: DiscountType.percent,
        discountValue: 15,
        applicableDays: const ['sat', 'sun'],
        startTime: '12:00',
        endTime: '22:00',
        validFrom: fixedTime,
        validTo: fixedTime.add(const Duration(days: 30)),
        minBillAmount: 500,
        maxDiscountAmount: 300,
        usageLimitPerDay: 100,
        autoApply: true,
        isActive: true,
        description: 'Weekend dining offer',
      );

      final restored = Offer.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.hotelId, original.hotelId);
      expect(restored.name, original.name);
      expect(restored.offerType, original.offerType);
      expect(restored.discountType, original.discountType);
      expect(restored.discountValue, original.discountValue);
      expect(restored.minBillAmount, original.minBillAmount);
      expect(restored.maxDiscountAmount, original.maxDiscountAmount);
      expect(restored.autoApply, original.autoApply);
      expect(restored.isActive, original.isActive);
    });

    test('Customer round-trips through toJson/fromJson', () {
      final original = Customer(
        id: 'cust_1',
        hotelId: 'hotel_a',
        name: 'Riya Sharma',
        phone: '+919811111111',
        email: 'riya@example.com',
        lastVisit: fixedTime,
        totalBookings: 4,
        totalSpent: 12500,
        loyaltyInfo: LoyaltyInfo(
          tierId: 'gold',
          totalPoints: 500,
          availablePoints: 350,
          lifetimeSpend: 12500,
          lastActivityAt: fixedTime,
        ),
      );

      final restored = Customer.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.hotelId, original.hotelId);
      expect(restored.name, original.name);
      expect(restored.phone, original.phone);
      expect(restored.email, original.email);
      expect(restored.totalBookings, original.totalBookings);
      expect(restored.totalSpent, original.totalSpent);
      expect(restored.loyaltyInfo, original.loyaltyInfo);
    });

    test('Booking round-trips through toJson/fromJson', () {
      final original = Booking(
        id: 'bk_1',
        hotelId: 'hotel_a',
        guestName: 'Arjun Mehta',
        guestPhone: '+919822222222',
        guestEmail: 'arjun@example.com',
        roomId: 'room_101',
        checkIn: fixedTime,
        checkOut: fixedTime.add(const Duration(days: 2)),
        totalAmount: 7000,
        status: BookingStatus.checkedIn,
        bookedBy: 'u_1',
        notes: 'Early check-in',
        numberOfGuests: 2,
        customerId: 'cust_1',
        paidAmount: 2000,
        paymentMethod: PaymentMethod.upi,
        paymentReference: 'UPI-999',
      );

      final restored = Booking.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.hotelId, original.hotelId);
      expect(restored.guestName, original.guestName);
      expect(restored.guestPhone, original.guestPhone);
      expect(restored.roomId, original.roomId);
      expect(restored.totalAmount, original.totalAmount);
      expect(restored.status, original.status);
      expect(restored.bookedBy, original.bookedBy);
      expect(restored.numberOfGuests, original.numberOfGuests);
      expect(restored.paidAmount, original.paidAmount);
      expect(restored.paymentMethod, original.paymentMethod);
    });

    test('AttendanceRecord round-trips through toJson/fromJson', () {
      final original = AttendanceRecord(
        id: 'att_1',
        hotelId: 'hotel_a',
        userId: 'u_1',
        userName: 'Ada Lovelace',
        date: fixedTime,
        checkIn: fixedTime,
        checkOut: fixedTime.add(const Duration(hours: 8)),
        status: AttendanceStatus.present,
        notes: 'On time',
        location: 'Front Desk',
      );

      final restored = AttendanceRecord.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.hotelId, original.hotelId);
      expect(restored.userId, original.userId);
      expect(restored.userName, original.userName);
      expect(restored.status, original.status);
      expect(restored.notes, original.notes);
      expect(restored.location, original.location);
      expect(restored.workHours, 8.0);
    });
  });
}
