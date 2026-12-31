part of '../database_service.dart';

/// Idempotent demo data seeder for showcase / dev environments.
/// Every document uses a deterministic ID, `SetOptions(merge: true)`, and
/// `isSeed: true` so it can be re-run safely and wiped before go-live.
extension DatabaseSeed on DatabaseService {
  Future<void> _put(DocumentReference ref, Map<String, dynamic> data) =>
      ref.set({...data, 'isSeed': true}, SetOptions(merge: true));

  Future<void> _putAll(
    CollectionReference col,
    List<BaseEntity> items,
  ) async {
    for (final item in items) {
      await _put(col.doc(item.id), item.toJson());
    }
  }

  /// Seed all root and tenant collections with deterministic demo data.
  Future<void> initializeDummyData(String hotelId) async {
    try {
      debugPrint('🌱 Seeding demo data for hotel $hotelId...');
      final now = DateTime.now();

      await _seedHotelAndSettings(hotelId, now);
      await _seedBillingRules(hotelId, now);
      await _seedStaffUsers(hotelId, now);
      await _seedTablesAndRooms(hotelId, now);
      final menu = await _seedMenu(hotelId, now);
      await _seedInventoryAndProcurement(hotelId, now);
      await _seedCrmLoyaltyAndOffers(hotelId, now);
      await _seedBookingsOrdersAndBilling(hotelId, now, menu);
      await _seedOperations(hotelId, now);
      await _seedEvents(hotelId, now);
      await _seedAuditLogs(hotelId, now);

      debugPrint('✅ Demo data seeding complete for $hotelId');
    } catch (e) {
      debugPrint('❌ Error seeding demo data: $e');
      rethrow;
    }
  }

  Future<void> _seedHotelAndSettings(String hotelId, DateTime now) async {
    final hotel = Hotel(
      id: hotelId,
      hotelId: hotelId,
      name: 'Sargon Grand Hotel & Kitchen',
      address: '42 Connaught Place, New Delhi 110001',
      phoneNumber: '+911140001234',
      email: 'reservations@sargongrand.in',
      website: 'https://sargongrand.in',
      taxId: '07AABCS1429B1Z5',
      ownerIds: const ['seed_user_owner'],
      status: 'active',
      enabledFeatures: const [
        'dashboard',
        'floorView',
        'staff',
        'customers',
        'rooms',
        'events',
        'inventory',
        'orders',
        'kds',
        'orderHistory',
        'checklists',
        'attendance',
        'incidents',
        'performance',
        'auditLogs',
        'offers',
        'loyalty',
      ],
      createdBy: 'system',
      createdOn: now,
    );
    await _put(_hotelDoc(hotelId), hotel.toJson());

    final settings = AppSettings(
      id: 'config',
      hotelId: hotelId,
      requiresPOApproval: true,
      createdBy: 'system',
      createdOn: now,
    );
    await _put(
      _hotelDoc(hotelId).collection('settings').doc(settings.id),
      settings.toJson(),
    );
  }

  Future<void> _seedBillingRules(String hotelId, DateTime now) async {
    final taxRules = <TaxRule>[
      TaxRule(id: 'gst_5', hotelId: hotelId, name: 'GST 5% (F&B)', cgstPercent: 2.5, sgstPercent: 2.5, createdOn: now),
      TaxRule(id: 'gst_12', hotelId: hotelId, name: 'GST 12% (Rooms)', cgstPercent: 6.0, sgstPercent: 6.0, createdOn: now),
      TaxRule(id: 'gst_18', hotelId: hotelId, name: 'GST 18% (Events)', cgstPercent: 9.0, sgstPercent: 9.0, createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('taxRules'), taxRules);

    final scRule = ServiceChargeRule(
      id: 'sc_10',
      hotelId: hotelId,
      name: 'Service Charge 10%',
      percent: 10.0,
      isOptional: true,
      createdOn: now,
    );
    await _put(
      _hotelDoc(hotelId).collection('serviceChargeRules').doc(scRule.id),
      scRule.toJson(),
    );
  }

  Future<void> _seedStaffUsers(String hotelId, DateTime now) async {
    final users = <User>[
      User(id: 'seed_user_owner', hotelId: hotelId, hotelIds: [hotelId], email: 'owner@sargon.com', name: 'Vikram Singhania', phoneNumber: '+919810000001', role: UserRole.owner, monthlySalary: 150000, createdOn: now),
      User(id: 'seed_user_manager', hotelId: hotelId, hotelIds: [hotelId], email: 'manager@sargon.com', name: 'Ananya Verma', phoneNumber: '+919810000002', role: UserRole.manager, monthlySalary: 75000, createdOn: now),
      User(id: 'seed_user_frontDesk', hotelId: hotelId, hotelIds: [hotelId], email: 'frontdesk@sargon.com', name: 'Riya Kapoor', phoneNumber: '+919810000003', role: UserRole.frontDesk, monthlySalary: 35000, createdOn: now),
      User(id: 'seed_user_chef', hotelId: hotelId, hotelIds: [hotelId], email: 'chef@sargon.com', name: 'Arjun Malhotra', phoneNumber: '+919810000004', role: UserRole.chef, monthlySalary: 68000, createdOn: now),
      User(id: 'seed_user_waiter_1', hotelId: hotelId, hotelIds: [hotelId], email: 'waiter@sargon.com', name: 'Karan Mehta', phoneNumber: '+919810000005', role: UserRole.waiter, paymentType: PaymentType.dailyWage, dailyWage: 750, createdOn: now),
      User(id: 'seed_user_waiter_2', hotelId: hotelId, hotelIds: [hotelId], email: 'waiter2@sargon.com', name: 'Deepak Nair', phoneNumber: '+919810000006', role: UserRole.waiter, paymentType: PaymentType.dailyWage, dailyWage: 700, createdOn: now),
      User(id: 'seed_user_housekeeping_1', hotelId: hotelId, hotelIds: [hotelId], email: 'housekeeping@sargon.com', name: 'Sunita Devi', phoneNumber: '+919810000007', role: UserRole.housekeeping, paymentType: PaymentType.dailyWage, dailyWage: 650, createdOn: now),
      User(id: 'seed_user_housekeeping_2', hotelId: hotelId, hotelIds: [hotelId], email: 'housekeeping2@sargon.com', name: 'Meena Kumari', phoneNumber: '+919810000008', role: UserRole.housekeeping, paymentType: PaymentType.dailyWage, dailyWage: 650, createdOn: now),
      User(id: 'seed_user_maintenance', hotelId: hotelId, hotelIds: [hotelId], email: 'maintenance@sargon.com', name: 'Ramesh Yadav', phoneNumber: '+919810000009', role: UserRole.maintenance, monthlySalary: 28000, createdOn: now),
      User(id: 'seed_user_security', hotelId: hotelId, hotelIds: [hotelId], email: 'security@sargon.com', name: 'Suresh Thakur', phoneNumber: '+919810000010', role: UserRole.security, monthlySalary: 24000, createdOn: now),
      User(id: 'seed_user_staff', hotelId: hotelId, hotelIds: [hotelId], email: 'staff@sargon.com', name: 'Pooja Joshi', phoneNumber: '+919810000011', role: UserRole.staff, monthlySalary: 22000, createdOn: now),
    ];
    await _putAll(firestore.collection('users'), users);
  }

  Future<void> _seedTablesAndRooms(String hotelId, DateTime now) async {
    final tables = <TableEntity>[
      // Indoor (T1-T6)
      TableEntity(id: 'seed_t1', hotelId: hotelId, name: 'Indoor Window 1', tableCode: 'T1', maxCapacity: 4, joinableTableIds: const ['seed_t2'], status: TableStatus.occupied, createdOn: now),
      TableEntity(id: 'seed_t2', hotelId: hotelId, name: 'Indoor Window 2', tableCode: 'T2', maxCapacity: 4, joinableTableIds: const ['seed_t1', 'seed_t3'], status: TableStatus.occupied, createdOn: now),
      TableEntity(id: 'seed_t3', hotelId: hotelId, name: 'Indoor Center 3', tableCode: 'T3', maxCapacity: 6, joinableTableIds: const ['seed_t2', 'seed_t6'], status: TableStatus.available, createdOn: now),
      TableEntity(id: 'seed_t4', hotelId: hotelId, name: 'Indoor Booth 4', tableCode: 'T4', maxCapacity: 4, status: TableStatus.billed, createdOn: now),
      TableEntity(id: 'seed_t5', hotelId: hotelId, name: 'Indoor Couple 5', tableCode: 'T5', maxCapacity: 2, status: TableStatus.cleaning, createdOn: now),
      TableEntity(id: 'seed_t6', hotelId: hotelId, name: 'Indoor Family 6', tableCode: 'T6', maxCapacity: 8, joinableTableIds: const ['seed_t3'], status: TableStatus.available, createdOn: now),
      // Outdoor (O1-O4)
      TableEntity(id: 'seed_o1', hotelId: hotelId, name: 'Outdoor Patio 1', tableCode: 'O1', maxCapacity: 4, joinableTableIds: const ['seed_o2'], status: TableStatus.available, createdOn: now),
      TableEntity(id: 'seed_o2', hotelId: hotelId, name: 'Outdoor Patio 2', tableCode: 'O2', maxCapacity: 4, joinableTableIds: const ['seed_o1'], status: TableStatus.reserved, createdOn: now),
      TableEntity(id: 'seed_o3', hotelId: hotelId, name: 'Garden Deck 3', tableCode: 'O3', maxCapacity: 6, joinableTableIds: const ['seed_o4'], status: TableStatus.occupied, createdOn: now),
      TableEntity(id: 'seed_o4', hotelId: hotelId, name: 'Garden Cabana 4', tableCode: 'O4', maxCapacity: 6, joinableTableIds: const ['seed_o3'], status: TableStatus.available, createdOn: now),
      // Bar (B1-B3)
      TableEntity(id: 'seed_b1', hotelId: hotelId, name: 'Bar Counter 1', tableCode: 'B1', maxCapacity: 2, isBarTable: true, status: TableStatus.available, createdOn: now),
      TableEntity(id: 'seed_b2', hotelId: hotelId, name: 'Bar High-Top 2', tableCode: 'B2', maxCapacity: 4, isBarTable: true, status: TableStatus.occupied, createdOn: now),
      TableEntity(id: 'seed_b3', hotelId: hotelId, name: 'Bar Lounge 3', tableCode: 'B3', maxCapacity: 4, isBarTable: true, status: TableStatus.reserved, createdOn: now),
      // Private (P1-P3)
      TableEntity(id: 'seed_p1', hotelId: hotelId, name: 'Private Dining A', tableCode: 'P1', maxCapacity: 10, joinableTableIds: const ['seed_p2'], status: TableStatus.reserved, createdOn: now),
      TableEntity(id: 'seed_p2', hotelId: hotelId, name: 'Private Dining B', tableCode: 'P2', maxCapacity: 12, joinableTableIds: const ['seed_p1', 'seed_p3'], status: TableStatus.available, createdOn: now),
      TableEntity(id: 'seed_p3', hotelId: hotelId, name: 'Private Heritage Suite C', tableCode: 'P3', maxCapacity: 16, joinableTableIds: const ['seed_p2'], status: TableStatus.cleaning, createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('tables'), tables);

    final rooms = <Room>[
      Room(id: 'seed_r101', hotelId: hotelId, roomNumber: '101', type: RoomType.single, status: RoomStatus.available, pricePerNight: 2800, floor: 1, capacity: 1, amenities: const ['WiFi', 'AC', 'TV'], createdOn: now),
      Room(id: 'seed_r102', hotelId: hotelId, roomNumber: '102', type: RoomType.double, status: RoomStatus.occupied, pricePerNight: 4200, floor: 1, capacity: 2, amenities: const ['WiFi', 'AC', 'TV', 'Mini Bar'], createdOn: now),
      Room(id: 'seed_r103', hotelId: hotelId, roomNumber: '103', type: RoomType.double, status: RoomStatus.cleaning, pricePerNight: 4200, floor: 1, capacity: 2, amenities: const ['WiFi', 'AC', 'TV'], createdOn: now),
      Room(id: 'seed_r201', hotelId: hotelId, roomNumber: '201', type: RoomType.deluxe, status: RoomStatus.occupied, pricePerNight: 5800, floor: 2, capacity: 3, amenities: const ['WiFi', 'AC', 'Smart TV', 'Mini Bar', 'Balcony'], createdOn: now),
      Room(id: 'seed_r202', hotelId: hotelId, roomNumber: '202', type: RoomType.deluxe, status: RoomStatus.reserved, pricePerNight: 5800, floor: 2, capacity: 3, amenities: const ['WiFi', 'AC', 'Smart TV', 'Mini Bar'], createdOn: now),
      Room(id: 'seed_r203', hotelId: hotelId, roomNumber: '203', type: RoomType.single, status: RoomStatus.maintenance, pricePerNight: 2800, floor: 2, capacity: 1, amenities: const ['WiFi', 'AC', 'TV'], createdOn: now),
      Room(id: 'seed_r301', hotelId: hotelId, roomNumber: '301', type: RoomType.suite, status: RoomStatus.available, pricePerNight: 9500, floor: 3, capacity: 4, amenities: const ['WiFi', 'AC', 'Smart TV', 'Mini Bar', 'Jacuzzi', 'Lounge'], createdOn: now),
      Room(id: 'seed_r302', hotelId: hotelId, roomNumber: '302', type: RoomType.suite, status: RoomStatus.available, pricePerNight: 11000, floor: 3, capacity: 4, amenities: const ['WiFi', 'AC', 'Smart TV', 'Mini Bar', 'Jacuzzi', 'Butler'], createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('rooms'), rooms);
  }

  Future<List<MenuItem>> _seedMenu(String hotelId, DateTime now) async {
    const chicken = ('seed_inv01', 'Chicken Breast', UnitType.kg);
    const paneer = ('seed_inv02', 'Paneer', UnitType.kg);
    const rice = ('seed_inv03', 'Basmati Rice', UnitType.kg);
    const oil = ('seed_inv04', 'Cooking Oil', UnitType.liters);
    const cream = ('seed_inv05', 'Fresh Cream', UnitType.liters);
    const butter = ('seed_inv06', 'Butter', UnitType.kg);
    const tomatoes = ('seed_inv07', 'Tomatoes', UnitType.kg);
    const onions = ('seed_inv08', 'Onions', UnitType.kg);
    const beer = ('seed_inv09', 'Kingfisher Ultra Cases', UnitType.bottles);
    const tonic = ('seed_inv10', 'Tonic Water', UnitType.bottles);
    const wine = ('seed_inv11', 'Sula Shiraz Bottles', UnitType.bottles);
    const espresso = ('seed_inv12', 'Espresso Beans', UnitType.kg);

    RecipeIngredient ing((String, String, UnitType) ref, double qty) =>
        RecipeIngredient(
          inventoryItemId: ref.$1,
          name: ref.$2,
          quantity: qty,
          unit: ref.$3,
        );

    final items = <MenuItem>[
      // Starters (5)
      MenuItem(id: 'seed_m01', hotelId: hotelId, name: 'Paneer Tikka', description: 'Char-grilled cottage cheese in spiced yogurt', price: 340, category: MenuCategory.starter, imageUrl: 'https://images.unsplash.com/photo-1567188040759-fb8a883dc6d8?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 18, recipe: [ing(paneer, 0.2), ing(oil, 0.03), ing(onions, 0.08), ing(tomatoes, 0.05)], createdOn: now),
      MenuItem(id: 'seed_m02', hotelId: hotelId, name: 'Chicken Malai Kebab', description: 'Creamy grilled chicken skewers with mint chutney', price: 420, category: MenuCategory.starter, imageUrl: 'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.nonVeg, preparationTimeMinutes: 20, recipe: [ing(chicken, 0.22), ing(cream, 0.06), ing(butter, 0.02)], createdOn: now),
      MenuItem(id: 'seed_m03', hotelId: hotelId, name: 'Crispy Corn Salt & Pepper', description: 'Wok-tossed sweet corn with scallions and chilli', price: 280, category: MenuCategory.starter, imageUrl: 'https://images.unsplash.com/photo-1541592106381-b31e9677c0e5?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 12, recipe: [ing(oil, 0.04), ing(onions, 0.06), ing(tomatoes, 0.04)], createdOn: now),
      MenuItem(id: 'seed_m04', hotelId: hotelId, name: 'Amritsari Fish Fry', description: 'Carom-seeded crispy fish fillets', price: 480, category: MenuCategory.starter, imageUrl: 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.nonVeg, preparationTimeMinutes: 18, recipe: [ing(oil, 0.06), ing(onions, 0.05), ing(tomatoes, 0.04)], createdOn: now),
      MenuItem(id: 'seed_m05', hotelId: hotelId, name: 'Masala Egg Bruschetta', description: 'Spiced scrambled egg on sourdough toast', price: 260, category: MenuCategory.starter, imageUrl: 'https://images.unsplash.com/photo-1525351484163-7529414344d8?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.eggiterian, preparationTimeMinutes: 10, recipe: [ing(butter, 0.02), ing(tomatoes, 0.06), ing(onions, 0.04)], createdOn: now),
      // Main Course (7)
      MenuItem(id: 'seed_m06', hotelId: hotelId, name: 'Butter Chicken', description: 'Tandoori chicken simmered in rich tomato makhani', price: 490, category: MenuCategory.mainCourse, imageUrl: 'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.nonVeg, preparationTimeMinutes: 25, recipe: [ing(chicken, 0.25), ing(tomatoes, 0.15), ing(cream, 0.06), ing(butter, 0.04)], createdOn: now),
      MenuItem(id: 'seed_m07', hotelId: hotelId, name: 'Dal Makhani', description: 'Slow-cooked black lentils finished with cream', price: 360, category: MenuCategory.mainCourse, imageUrl: 'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 15, recipe: [ing(butter, 0.04), ing(cream, 0.05), ing(tomatoes, 0.1), ing(onions, 0.05)], createdOn: now),
      MenuItem(id: 'seed_m08', hotelId: hotelId, name: 'Paneer Lababdar', description: 'Cottage cheese cubes in velvety onion-tomato gravy', price: 390, category: MenuCategory.mainCourse, imageUrl: 'https://images.unsplash.com/photo-1631452180519-c014fe946bc7?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 20, recipe: [ing(paneer, 0.2), ing(tomatoes, 0.14), ing(onions, 0.08), ing(cream, 0.05)], createdOn: now),
      MenuItem(id: 'seed_m09', hotelId: hotelId, name: 'Mutton Rogan Josh', description: 'Kashmiri braised lamb curry with aromatic spices', price: 620, category: MenuCategory.mainCourse, imageUrl: 'https://images.unsplash.com/photo-1585937421612-70a008356fbe?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.nonVeg, preparationTimeMinutes: 30, recipe: [ing(onions, 0.12), ing(tomatoes, 0.1), ing(oil, 0.04), ing(butter, 0.02)], createdOn: now),
      MenuItem(id: 'seed_m10', hotelId: hotelId, name: 'Hyderabadi Veg Biryani', description: 'Saffron basmati rice layered with vegetables', price: 380, category: MenuCategory.mainCourse, imageUrl: 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 22, recipe: [ing(rice, 0.18), ing(onions, 0.08), ing(tomatoes, 0.06), ing(oil, 0.03)], createdOn: now),
      MenuItem(id: 'seed_m11', hotelId: hotelId, name: 'Chicken Dum Biryani', description: 'Fragrant slow-cooked chicken and basmati rice', price: 460, category: MenuCategory.mainCourse, imageUrl: 'https://images.unsplash.com/photo-1589302168068-964664d93dc0?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.nonVeg, preparationTimeMinutes: 25, recipe: [ing(chicken, 0.22), ing(rice, 0.18), ing(onions, 0.08), ing(oil, 0.03)], createdOn: now),
      MenuItem(id: 'seed_m12', hotelId: hotelId, name: 'Garlic Butter Naan', description: 'Tandoor-baked leavened flatbread with garlic butter', price: 95, category: MenuCategory.mainCourse, imageUrl: 'https://images.unsplash.com/photo-1601050690597-df0568f70950?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 8, recipe: [ing(butter, 0.02), ing(oil, 0.01)], createdOn: now),
      // Desserts (4)
      MenuItem(id: 'seed_m13', hotelId: hotelId, name: 'Gulab Jamun', description: 'Warm milk dumplings in cardamom rose syrup', price: 180, category: MenuCategory.dessert, imageUrl: 'https://images.unsplash.com/photo-1666190092159-3171cf0fbb12?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 6, recipe: [ing(cream, 0.04), ing(butter, 0.015)], createdOn: now),
      MenuItem(id: 'seed_m14', hotelId: hotelId, name: 'Rasmalai', description: 'Saffron milk-soaked paneer medallions', price: 220, category: MenuCategory.dessert, imageUrl: 'https://images.unsplash.com/photo-1571115177098-24ec42ed204d?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 5, recipe: [ing(paneer, 0.1), ing(cream, 0.08)], createdOn: now),
      MenuItem(id: 'seed_m15', hotelId: hotelId, name: 'Warm Chocolate Brownie', description: 'Fudgy walnut brownie with vanilla gelato', price: 280, category: MenuCategory.dessert, imageUrl: 'https://images.unsplash.com/photo-1606313564200-e75d5e30476c?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.eggiterian, preparationTimeMinutes: 10, recipe: [ing(butter, 0.03), ing(cream, 0.04)], createdOn: now),
      MenuItem(id: 'seed_m16', hotelId: hotelId, name: 'Mango Kulfi', description: 'Traditional Alphonso mango frozen dessert', price: 200, category: MenuCategory.dessert, imageUrl: 'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 4, recipe: [ing(cream, 0.08), ing(butter, 0.01)], createdOn: now),
      // Drinks (4)
      MenuItem(id: 'seed_m17', hotelId: hotelId, name: 'Fresh Lime Soda', description: 'Chilled sweet, salted, or mixed lime soda', price: 110, category: MenuCategory.drink, imageUrl: 'https://images.unsplash.com/photo-1513558161293-cdaf765ed2fd?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 4, recipe: [ing(tonic, 0.5)], createdOn: now),
      MenuItem(id: 'seed_m18', hotelId: hotelId, name: 'Masala Chai', description: 'Spiced Assam tea brewed with ginger and cardamom', price: 90, category: MenuCategory.drink, imageUrl: 'https://images.unsplash.com/photo-1544787219-7f47ccb76574?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 6, recipe: [ing(cream, 0.03)], createdOn: now),
      MenuItem(id: 'seed_m19', hotelId: hotelId, name: 'Virgin Mojito', description: 'Muddled fresh mint, lime, and sparkling soda', price: 190, category: MenuCategory.drink, imageUrl: 'https://images.unsplash.com/photo-1551538827-9c037cb4f32a?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 5, recipe: [ing(tonic, 0.5)], createdOn: now),
      MenuItem(id: 'seed_m20', hotelId: hotelId, name: 'Cold Coffee', description: 'Creamy iced espresso blended with milk', price: 210, category: MenuCategory.drink, imageUrl: 'https://images.unsplash.com/photo-1461023058943-07fcbe16d735?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 5, recipe: [ing(espresso, 0.02), ing(cream, 0.05)], createdOn: now),
      // Alcohol (6)
      MenuItem(id: 'seed_m21', hotelId: hotelId, name: 'Kingfisher Ultra', description: '330ml chilled lager bottle', price: 260, category: MenuCategory.alcohol, imageUrl: 'https://images.unsplash.com/photo-1608270586620-248524c67de9?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 2, recipe: [ing(beer, 1)], createdOn: now),
      MenuItem(id: 'seed_m22', hotelId: hotelId, name: 'Old Fashioned', description: 'Bourbon stirred with bitters and orange peel', price: 540, category: MenuCategory.alcohol, imageUrl: 'https://images.unsplash.com/photo-1470337458703-46ad1756a187?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 5, recipe: [ing(tonic, 0.25)], createdOn: now),
      MenuItem(id: 'seed_m23', hotelId: hotelId, name: 'Sula Shiraz Red Wine', description: '150ml glass of Indian reserve red wine', price: 480, category: MenuCategory.alcohol, imageUrl: 'https://images.unsplash.com/photo-1510812431401-41d2bd2722f3?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 2, recipe: [ing(wine, 0.2)], createdOn: now),
      MenuItem(id: 'seed_m24', hotelId: hotelId, name: 'Hendrick\'s Gin & Tonic', description: 'Cucumber-infused gin with botanical tonic', price: 620, category: MenuCategory.alcohol, imageUrl: 'https://images.unsplash.com/photo-1514362545857-3bc16c4c7d1b?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 4, recipe: [ing(tonic, 1)], createdOn: now),
      MenuItem(id: 'seed_m35', hotelId: hotelId, name: 'Amrut Single Malt', description: '60ml neat or on the rocks Indian single malt', price: 850, category: MenuCategory.alcohol, imageUrl: 'https://images.unsplash.com/photo-1527281400683-1aae777175f8?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 2, recipe: [ing(tonic, 0.25)], createdOn: now),
      MenuItem(id: 'seed_m36', hotelId: hotelId, name: 'Spicy Guava Margarita', description: 'Tequila shaken with pink guava and chilli salt rim', price: 560, category: MenuCategory.alcohol, imageUrl: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 5, recipe: [ing(tonic, 0.5)], createdOn: now),
      // Extra Starters (3 -> 8 total)
      MenuItem(id: 'seed_m25', hotelId: hotelId, name: 'Hara Bhara Kebab', description: 'Spinach, peas, and potato patties stuffed with cheese', price: 290, category: MenuCategory.starter, imageUrl: 'https://images.unsplash.com/photo-1601050690117-94f5f6fa8bd7?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 14, recipe: [ing(paneer, 0.06), ing(onions, 0.05), ing(oil, 0.04)], createdOn: now),
      MenuItem(id: 'seed_m26', hotelId: hotelId, name: 'Tandoori Prawns', description: 'Jumbo tiger prawns marinated in ajwain and Kashmiri chilli', price: 680, category: MenuCategory.starter, imageUrl: 'https://images.unsplash.com/photo-1565680018434-b513d5e5fd47?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.nonVeg, preparationTimeMinutes: 20, recipe: [ing(butter, 0.03), ing(oil, 0.02), ing(onions, 0.05)], createdOn: now),
      MenuItem(id: 'seed_m27', hotelId: hotelId, name: 'Dahi Ke Kebab', description: 'Melt-in-mouth hung curd medallions with cardamom', price: 320, category: MenuCategory.starter, imageUrl: 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 15, recipe: [ing(paneer, 0.08), ing(cream, 0.03), ing(oil, 0.03)], createdOn: now),
      // Extra Main Course (3 -> 10 total)
      MenuItem(id: 'seed_m28', hotelId: hotelId, name: 'Palak Paneer', description: 'Fresh spinach puree simmered with malai paneer cubes', price: 370, category: MenuCategory.mainCourse, imageUrl: 'https://images.unsplash.com/photo-1618449840665-9ed506d73a34?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 18, recipe: [ing(paneer, 0.18), ing(tomatoes, 0.08), ing(onions, 0.06), ing(cream, 0.04)], createdOn: now),
      MenuItem(id: 'seed_m29', hotelId: hotelId, name: 'Malai Kofta', description: 'Cottage cheese dumplings in rich cashew saffron gravy', price: 410, category: MenuCategory.mainCourse, imageUrl: 'https://images.unsplash.com/photo-1565557623262-b51c2513a641?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 22, recipe: [ing(paneer, 0.15), ing(cream, 0.06), ing(butter, 0.03), ing(tomatoes, 0.1)], createdOn: now),
      MenuItem(id: 'seed_m30', hotelId: hotelId, name: 'Goan Fish Curry', description: 'Coastal coconut and kokum tangy fish curry', price: 560, category: MenuCategory.mainCourse, imageUrl: 'https://images.unsplash.com/photo-1626777552726-4a6b54c97e46?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.nonVeg, preparationTimeMinutes: 24, recipe: [ing(tomatoes, 0.12), ing(onions, 0.08), ing(oil, 0.04)], createdOn: now),
      // Extra Desserts (2 -> 6 total)
      MenuItem(id: 'seed_m31', hotelId: hotelId, name: 'Gajar Ka Halwa', description: 'Slow-cooked red carrot pudding with khoya and nuts', price: 210, category: MenuCategory.dessert, imageUrl: 'https://images.unsplash.com/photo-1551024601-bec78aea704b?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 8, recipe: [ing(butter, 0.03), ing(cream, 0.05)], createdOn: now),
      MenuItem(id: 'seed_m32', hotelId: hotelId, name: 'Shahi Tukda', description: 'Crisp saffron bread layered with rabri and pistachios', price: 240, category: MenuCategory.dessert, imageUrl: 'https://images.unsplash.com/photo-1551024506-0bccd828d307?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 6, recipe: [ing(cream, 0.06), ing(butter, 0.025)], createdOn: now),
      // Extra Drinks (2 -> 6 total)
      MenuItem(id: 'seed_m33', hotelId: hotelId, name: 'Sweet Mango Lassi', description: 'Thick churned yogurt blended with Alphonso mango', price: 150, category: MenuCategory.drink, imageUrl: 'https://images.unsplash.com/photo-1546173159-315724a31696?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 4, recipe: [ing(cream, 0.05)], createdOn: now),
      MenuItem(id: 'seed_m34', hotelId: hotelId, name: 'Aam Panna Cooler', description: 'Raw mango cooler with roasted cumin and black salt', price: 130, category: MenuCategory.drink, imageUrl: 'https://images.unsplash.com/photo-1536935338788-846bb9981813?auto=format&fit=crop&w=600&q=80', dietaryType: DietaryType.veg, preparationTimeMinutes: 4, recipe: [ing(tonic, 0.5)], createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('menu_items'), items);
    return items;
  }

  Future<void> _seedInventoryAndProcurement(String hotelId, DateTime now) async {
    final vendors = <Vendor>[
      Vendor(id: 'seed_v1', hotelId: hotelId, name: 'Fresh Farms Produce', category: VendorCategory.vegetables, contactPerson: 'Rajesh Kumar', phoneNumber: '+919876500101', email: 'rajesh@freshfarms.in', paymentTerms: PaymentTerms.net15, isPreferred: true, gstNumber: '07AABCF1234A1Z1', createdOn: now),
      Vendor(id: 'seed_v2', hotelId: hotelId, name: 'Capital Dairy Co.', category: VendorCategory.dairy, contactPerson: 'Neha Gupta', phoneNumber: '+919876500102', email: 'orders@capitaldairy.in', paymentTerms: PaymentTerms.net7, isPreferred: true, gstNumber: '07AABCC5678B1Z2', createdOn: now),
      Vendor(id: 'seed_v3', hotelId: hotelId, name: 'Metro Beverages', category: VendorCategory.beverages, contactPerson: 'Priya Sharma', phoneNumber: '+919876500103', email: 'sales@metrobev.in', paymentTerms: PaymentTerms.net30, createdOn: now),
      Vendor(id: 'seed_v4', hotelId: hotelId, name: 'Apex Hospitality Supplies', category: VendorCategory.housekeeping, contactPerson: 'Sandeep Jain', phoneNumber: '+919876500104', email: 'b2b@apexsupplies.in', paymentTerms: PaymentTerms.net30, createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('vendors'), vendors);

    // 16 items; 4 intentionally below minQuantity (low-stock alerts)
    final inventory = <InventoryItem>[
      InventoryItem(id: 'seed_inv01', hotelId: hotelId, name: 'Chicken Breast', category: ItemCategory.food, quantity: 28, minQuantity: 10, unit: UnitType.kg, pricePerUnit: 290, vendorId: 'seed_v1', lastRestockedAt: now.subtract(const Duration(days: 2)), createdOn: now),
      InventoryItem(id: 'seed_inv02', hotelId: hotelId, name: 'Paneer', category: ItemCategory.food, quantity: 6, minQuantity: 12, unit: UnitType.kg, pricePerUnit: 340, vendorId: 'seed_v2', lastRestockedAt: now.subtract(const Duration(days: 5)), createdOn: now), // LOW
      InventoryItem(id: 'seed_inv03', hotelId: hotelId, name: 'Basmati Rice', category: ItemCategory.food, quantity: 65, minQuantity: 20, unit: UnitType.kg, pricePerUnit: 115, vendorId: 'seed_v1', createdOn: now),
      InventoryItem(id: 'seed_inv04', hotelId: hotelId, name: 'Cooking Oil', category: ItemCategory.food, quantity: 38, minQuantity: 15, unit: UnitType.liters, pricePerUnit: 155, vendorId: 'seed_v1', createdOn: now),
      InventoryItem(id: 'seed_inv05', hotelId: hotelId, name: 'Fresh Cream', category: ItemCategory.food, quantity: 4, minQuantity: 10, unit: UnitType.liters, pricePerUnit: 240, vendorId: 'seed_v2', createdOn: now), // LOW
      InventoryItem(id: 'seed_inv06', hotelId: hotelId, name: 'Butter', category: ItemCategory.food, quantity: 14, minQuantity: 6, unit: UnitType.kg, pricePerUnit: 520, vendorId: 'seed_v2', createdOn: now),
      InventoryItem(id: 'seed_inv07', hotelId: hotelId, name: 'Tomatoes', category: ItemCategory.food, quantity: 22, minQuantity: 10, unit: UnitType.kg, pricePerUnit: 45, vendorId: 'seed_v1', createdOn: now),
      InventoryItem(id: 'seed_inv08', hotelId: hotelId, name: 'Onions', category: ItemCategory.food, quantity: 35, minQuantity: 15, unit: UnitType.kg, pricePerUnit: 38, vendorId: 'seed_v1', createdOn: now),
      InventoryItem(id: 'seed_inv09', hotelId: hotelId, name: 'Kingfisher Ultra Cases', category: ItemCategory.beverage, quantity: 48, minQuantity: 24, unit: UnitType.bottles, pricePerUnit: 110, vendorId: 'seed_v3', createdOn: now),
      InventoryItem(id: 'seed_inv10', hotelId: hotelId, name: 'Tonic Water', category: ItemCategory.beverage, quantity: 10, minQuantity: 24, unit: UnitType.bottles, pricePerUnit: 55, vendorId: 'seed_v3', createdOn: now), // LOW
      InventoryItem(id: 'seed_inv11', hotelId: hotelId, name: 'Sula Shiraz Bottles', category: ItemCategory.beverage, quantity: 18, minQuantity: 8, unit: UnitType.bottles, pricePerUnit: 780, vendorId: 'seed_v3', createdOn: now),
      InventoryItem(id: 'seed_inv12', hotelId: hotelId, name: 'Espresso Beans', category: ItemCategory.beverage, quantity: 8, minQuantity: 3, unit: UnitType.kg, pricePerUnit: 950, vendorId: 'seed_v3', createdOn: now),
      InventoryItem(id: 'seed_inv13', hotelId: hotelId, name: 'Bath Towels', category: ItemCategory.housekeeping, quantity: 96, minQuantity: 30, unit: UnitType.pieces, pricePerUnit: 180, vendorId: 'seed_v4', createdOn: now),
      InventoryItem(id: 'seed_inv14', hotelId: hotelId, name: 'Guest Amenity Kits', category: ItemCategory.housekeeping, quantity: 14, minQuantity: 40, unit: UnitType.packs, pricePerUnit: 95, vendorId: 'seed_v4', createdOn: now), // LOW
      InventoryItem(id: 'seed_inv15', hotelId: hotelId, name: 'Surface Disinfectant', category: ItemCategory.housekeeping, quantity: 25, minQuantity: 10, unit: UnitType.liters, pricePerUnit: 140, vendorId: 'seed_v4', createdOn: now),
      InventoryItem(id: 'seed_inv16', hotelId: hotelId, name: 'LED Bulbs 9W', category: ItemCategory.maintenance, quantity: 40, minQuantity: 15, unit: UnitType.pieces, pricePerUnit: 110, vendorId: 'seed_v4', createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('inventory'), inventory);

    final pos = <PurchaseOrder>[
      PurchaseOrder(
        id: 'seed_po_1',
        hotelId: hotelId,
        poNumber: 'PO-2026-001',
        vendorId: 'seed_v2',
        vendorName: 'Capital Dairy Co.',
        status: POStatus.pendingApproval,
        expectedDeliveryDate: now.add(const Duration(days: 2)),
        notes: 'Urgent paneer & fresh cream restock',
        taxAmount: 324,
        lineItems: const [
          POLineItem(id: 'l1', inventoryItemId: 'seed_inv02', itemName: 'Paneer', unit: UnitType.kg, orderedQuantity: 15, pricePerUnit: 340),
          POLineItem(id: 'l2', inventoryItemId: 'seed_inv05', itemName: 'Fresh Cream', unit: UnitType.liters, orderedQuantity: 12, pricePerUnit: 240),
        ],
        createdOn: now.subtract(const Duration(hours: 6)),
      ),
      PurchaseOrder(
        id: 'seed_po_2',
        hotelId: hotelId,
        poNumber: 'PO-2026-002',
        vendorId: 'seed_v3',
        vendorName: 'Metro Beverages',
        status: POStatus.sent,
        expectedDeliveryDate: now.add(const Duration(days: 3)),
        shippingCost: 250,
        taxAmount: 475,
        lineItems: const [
          POLineItem(id: 'l1', inventoryItemId: 'seed_inv10', itemName: 'Tonic Water', unit: UnitType.bottles, orderedQuantity: 48, pricePerUnit: 55),
        ],
        createdOn: now.subtract(const Duration(days: 2)),
      ),
      PurchaseOrder(
        id: 'seed_po_3',
        hotelId: hotelId,
        poNumber: 'PO-2026-003',
        vendorId: 'seed_v1',
        vendorName: 'Fresh Farms Produce',
        status: POStatus.completed,
        expectedDeliveryDate: now.subtract(const Duration(days: 4)),
        lineItems: const [
          POLineItem(id: 'l1', inventoryItemId: 'seed_inv01', itemName: 'Chicken Breast', unit: UnitType.kg, orderedQuantity: 25, receivedQuantity: 25, pricePerUnit: 290),
          POLineItem(id: 'l2', inventoryItemId: 'seed_inv03', itemName: 'Basmati Rice', unit: UnitType.kg, orderedQuantity: 50, receivedQuantity: 50, pricePerUnit: 115),
        ],
        createdOn: now.subtract(const Duration(days: 6)),
      ),
    ];
    await _putAll(_hotelDoc(hotelId).collection('purchaseOrders'), pos);

    final grns = <GoodsReceiptNote>[
      GoodsReceiptNote(
        id: 'seed_grn_1',
        hotelId: hotelId,
        grnNumber: 'GRN-2026-001',
        purchaseOrderId: 'seed_po_3',
        purchaseOrderNumber: 'PO-2026-003',
        vendorId: 'seed_v1',
        vendorName: 'Fresh Farms Produce',
        receivedAt: now.subtract(const Duration(days: 4)),
        receivedBy: 'seed_user_manager',
        receivedByName: 'Ananya Verma',
        deliveryPersonName: 'Mohan Lal',
        deliveryPersonPhone: '+919876500999',
        invoiceNumber: 'FF-INV-8821',
        lineItems: const [
          GRNLineItem(id: 'g1', inventoryItemId: 'seed_inv01', itemName: 'Chicken Breast', unit: UnitType.kg, quantityReceived: 25, pricePerUnit: 290),
          GRNLineItem(id: 'g2', inventoryItemId: 'seed_inv03', itemName: 'Basmati Rice', unit: UnitType.kg, quantityReceived: 50, pricePerUnit: 115),
        ],
        createdOn: now.subtract(const Duration(days: 4)),
      ),
      GoodsReceiptNote(
        id: 'seed_grn_2',
        hotelId: hotelId,
        grnNumber: 'GRN-2026-002',
        vendorId: 'seed_v4',
        vendorName: 'Apex Hospitality Supplies',
        receivedAt: now.subtract(const Duration(days: 8)),
        receivedBy: 'seed_user_housekeeping_1',
        receivedByName: 'Sunita Devi',
        invoiceNumber: 'APX-4410',
        notes: 'Direct purchase of housekeeping stock',
        lineItems: const [
          GRNLineItem(id: 'g1', inventoryItemId: 'seed_inv13', itemName: 'Bath Towels', unit: UnitType.pieces, quantityReceived: 40, pricePerUnit: 180),
        ],
        createdOn: now.subtract(const Duration(days: 8)),
      ),
    ];
    await _putAll(_hotelDoc(hotelId).collection('goodsReceipts'), grns);
  }

  Future<void> _seedCrmLoyaltyAndOffers(String hotelId, DateTime now) async {
    final tiers = <LoyaltyTier>[
      LoyaltyTier(id: 'seed_tier_bronze', hotelId: hotelId, name: 'Bronze', minSpend: 0, earnMultiplier: 1.0, benefits: const ['5% birthday discount'], createdOn: now),
      LoyaltyTier(id: 'seed_tier_silver', hotelId: hotelId, name: 'Silver', minSpend: 15000, earnMultiplier: 1.5, benefits: const ['Free dessert', 'Priority seating'], createdOn: now),
      LoyaltyTier(id: 'seed_tier_gold', hotelId: hotelId, name: 'Gold', minSpend: 50000, earnMultiplier: 2.0, redeemMultiplier: 1.25, benefits: const ['Room upgrade', 'Complimentary breakfast', 'Late checkout'], createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('loyalty_tiers'), tiers);

    final rules = <PointRule>[
      PointRule(id: 'seed_pr_bill', hotelId: hotelId, earnType: PointEarnType.billAmount, earnValue: 1, minBillAmount: 500, createdOn: now),
      PointRule(id: 'seed_pr_alcohol', hotelId: hotelId, earnType: PointEarnType.category, earnValue: 2, applicableCategoryIds: const ['alcohol'], minBillAmount: 1000, createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('point_rules'), rules);

    final customers = <Customer>[
      Customer(id: 'seed_c1', hotelId: hotelId, name: 'Amit Patel', phone: '+919988776601', email: 'amit.patel@example.com', totalBookings: 6, totalSpent: 58400, lastVisit: now, loyaltyInfo: LoyaltyInfo(tierId: 'seed_tier_gold', totalPoints: 2450, availablePoints: 1850, lifetimeSpend: 58400, lastActivityAt: now), createdOn: now),
      Customer(id: 'seed_c2', hotelId: hotelId, name: 'Sneha Reddy', phone: '+919988776602', email: 'sneha.reddy@example.com', totalBookings: 4, totalSpent: 24600, lastVisit: now.subtract(const Duration(days: 2)), loyaltyInfo: const LoyaltyInfo(tierId: 'seed_tier_silver', totalPoints: 980, availablePoints: 780, lifetimeSpend: 24600), createdOn: now),
      Customer(id: 'seed_c3', hotelId: hotelId, name: 'Rohan Kulkarni', phone: '+919988776603', email: 'rohan.k@example.com', totalBookings: 3, totalSpent: 19200, lastVisit: now.subtract(const Duration(days: 5)), loyaltyInfo: const LoyaltyInfo(tierId: 'seed_tier_silver', totalPoints: 640, availablePoints: 640, lifetimeSpend: 19200), createdOn: now),
      Customer(id: 'seed_c4', hotelId: hotelId, name: 'Kavita Deshmukh', phone: '+919988776604', email: 'kavita.d@example.com', totalBookings: 8, totalSpent: 74500, lastVisit: now.subtract(const Duration(days: 1)), loyaltyInfo: const LoyaltyInfo(tierId: 'seed_tier_gold', totalPoints: 3200, availablePoints: 2400, lifetimeSpend: 74500), createdOn: now),
      Customer(id: 'seed_c5', hotelId: hotelId, name: 'Siddharth Rao', phone: '+919988776605', email: 'sid.rao@example.com', totalBookings: 1, totalSpent: 3400, lastVisit: now.subtract(const Duration(days: 10)), loyaltyInfo: const LoyaltyInfo(tierId: 'seed_tier_bronze', totalPoints: 120, availablePoints: 120, lifetimeSpend: 3400), createdOn: now),
      Customer(id: 'seed_c6', hotelId: hotelId, name: 'Nandini Iyer', phone: '+919988776606', email: 'nandini.i@example.com', totalBookings: 2, totalSpent: 8900, lastVisit: now.subtract(const Duration(days: 7)), loyaltyInfo: const LoyaltyInfo(tierId: 'seed_tier_bronze', totalPoints: 290, availablePoints: 290, lifetimeSpend: 8900), createdOn: now),
      Customer(id: 'seed_c7', hotelId: hotelId, name: 'Harsh Vardhan', phone: '+919988776607', email: 'harsh.v@example.com', totalBookings: 3, totalSpent: 17500, lastVisit: now.subtract(const Duration(days: 4)), loyaltyInfo: const LoyaltyInfo(tierId: 'seed_tier_silver', totalPoints: 520, availablePoints: 420, lifetimeSpend: 17500), createdOn: now),
      Customer(id: 'seed_c8', hotelId: hotelId, name: 'Divya Menon', phone: '+919988776608', email: 'divya.m@example.com', totalBookings: 1, totalSpent: 2150, lastVisit: now.subtract(const Duration(days: 14)), loyaltyInfo: const LoyaltyInfo(tierId: 'seed_tier_bronze', totalPoints: 75, availablePoints: 75, lifetimeSpend: 2150), createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('customers'), customers);

    final offers = <Offer>[
      Offer(id: 'seed_offer_welcome', hotelId: hotelId, name: 'Welcome 10% Off', offerType: OfferType.bill, discountType: DiscountType.percent, discountValue: 10, minBillAmount: 500, maxDiscountAmount: 250, description: 'First visit discount', createdOn: now),
      Offer(id: 'seed_offer_starter', hotelId: hotelId, name: 'Flat ₹100 Off Starters', offerType: OfferType.category, discountType: DiscountType.flat, discountValue: 100, applicableCategoryIds: const ['starter'], minBillAmount: 600, description: 'Evening starter combo offer', createdOn: now),
      Offer(id: 'seed_offer_biryani', hotelId: hotelId, name: 'Biryani Fest 15%', offerType: OfferType.item, discountType: DiscountType.percent, discountValue: 15, applicableItemIds: const ['seed_m10', 'seed_m11'], description: 'Weekend biryani special', createdOn: now),
      Offer(id: 'seed_offer_promo', hotelId: hotelId, name: 'SARGON200', offerType: OfferType.promo, discountType: DiscountType.flat, discountValue: 200, minBillAmount: 1500, usageLimitPerDay: 50, description: 'Promo code for repeat guests', createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('offers'), offers);

    final happyHours = <HappyHour>[
      HappyHour(id: 'seed_hh_evening', hotelId: hotelId, name: 'Evening Happy Hour', applicableDays: const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'], startTime: '17:00', endTime: '19:30', applicableCategoryIds: const ['alcohol'], discountType: DiscountType.percent, discountValue: 20, createdOn: now),
      HappyHour(id: 'seed_hh_afternoon', hotelId: hotelId, name: 'Mocktail & Coffee Break', applicableDays: const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'], startTime: '14:00', endTime: '16:30', applicableCategoryIds: const ['drink'], discountType: DiscountType.percent, discountValue: 15, createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('happy_hours'), happyHours);
  }

  Future<void> _seedBookingsOrdersAndBilling(
    String hotelId,
    DateTime now,
    List<MenuItem> menu,
  ) async {
    MenuItem item(String id) => menu.firstWhere((m) => m.id == id);

    final bookings = <Booking>[
      Booking(id: 'seed_bk1', hotelId: hotelId, guestName: 'Amit Patel', guestPhone: '+919988776601', guestEmail: 'amit.patel@example.com', roomId: 'seed_r102', checkIn: now.subtract(const Duration(days: 1)), checkOut: now.add(const Duration(days: 2)), totalAmount: 12600, status: BookingStatus.checkedIn, bookedBy: 'seed_user_frontDesk', customerId: 'seed_c1', numberOfGuests: 2, paidAmount: 5000, paymentMethod: PaymentMethod.upi, createdOn: now.subtract(const Duration(days: 2))),
      Booking(id: 'seed_bk2', hotelId: hotelId, guestName: 'Kavita Deshmukh', guestPhone: '+919988776604', guestEmail: 'kavita.d@example.com', roomId: 'seed_r201', checkIn: now, checkOut: now.add(const Duration(days: 3)), totalAmount: 17400, status: BookingStatus.checkedIn, bookedBy: 'seed_user_frontDesk', customerId: 'seed_c4', numberOfGuests: 2, paidAmount: 10000, paymentMethod: PaymentMethod.card, createdOn: now.subtract(const Duration(days: 3))),
      Booking(id: 'seed_bk3', hotelId: hotelId, guestName: 'Harsh Vardhan', guestPhone: '+919988776607', roomId: 'seed_r202', checkIn: now.add(const Duration(days: 2)), checkOut: now.add(const Duration(days: 4)), totalAmount: 11600, status: BookingStatus.confirmed, bookedBy: 'seed_user_frontDesk', customerId: 'seed_c7', numberOfGuests: 2, paidAmount: 2000, paymentMethod: PaymentMethod.upi, createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('bookings'), bookings);

    final activeOrders = <Order>[
      Order(
        id: 'seed_ord_active_1',
        hotelId: hotelId,
        tableId: 'seed_t1',
        tableNumber: 'T1',
        status: OrderStatus.pending,
        paxCount: 3,
        waiterName: 'Karan Mehta',
        guestName: 'Walk-in Guest',
        openedAt: now.subtract(const Duration(minutes: 8)),
        createdOn: now.subtract(const Duration(minutes: 8)),
        items: [
          OrderItem(id: 'oi_a1_1', menuItemId: 'seed_m01', categoryId: 'starter', name: item('seed_m01').name, price: item('seed_m01').price, quantity: 1, course: CourseType.starters, kdsStatus: KdsStatus.pending, expectedPrepTimeMinutes: 18),
          OrderItem(id: 'oi_a1_2', menuItemId: 'seed_m19', categoryId: 'drink', name: item('seed_m19').name, price: item('seed_m19').price, quantity: 2, course: CourseType.drinks, kdsStatus: KdsStatus.pending, expectedPrepTimeMinutes: 5),
        ],
      ),
      Order(
        id: 'seed_ord_active_2',
        hotelId: hotelId,
        tableId: 'seed_t2',
        tableNumber: 'T2',
        status: OrderStatus.cooking,
        priority: OrderPriority.rush,
        paxCount: 4,
        waiterName: 'Karan Mehta',
        customerId: 'seed_c2',
        guestName: 'Sneha Reddy',
        orderNotes: 'Rush order — anniversary dinner',
        openedAt: now.subtract(const Duration(minutes: 28)),
        createdOn: now.subtract(const Duration(minutes: 28)),
        items: [
          OrderItem(id: 'oi_a2_1', menuItemId: 'seed_m02', categoryId: 'starter', name: item('seed_m02').name, price: item('seed_m02').price, quantity: 1, course: CourseType.starters, kdsStatus: KdsStatus.served, firedAt: now.subtract(const Duration(minutes: 25)), expectedPrepTimeMinutes: 20),
          OrderItem(id: 'oi_a2_2', menuItemId: 'seed_m06', categoryId: 'mainCourse', name: item('seed_m06').name, price: item('seed_m06').price, quantity: 2, course: CourseType.mains, kdsStatus: KdsStatus.preparing, firedAt: now.subtract(const Duration(minutes: 18)), expectedPrepTimeMinutes: 25),
          OrderItem(id: 'oi_a2_3', menuItemId: 'seed_m12', categoryId: 'mainCourse', name: item('seed_m12').name, price: item('seed_m12').price, quantity: 4, course: CourseType.mains, kdsStatus: KdsStatus.fired, firedAt: now.subtract(const Duration(minutes: 6)), expectedPrepTimeMinutes: 8),
        ],
      ),
      Order(
        id: 'seed_ord_active_3',
        hotelId: hotelId,
        tableId: 'seed_o3',
        tableNumber: 'O3',
        status: OrderStatus.ready,
        priority: OrderPriority.vip,
        paxCount: 5,
        waiterName: 'Deepak Nair',
        customerId: 'seed_c4',
        guestName: 'Kavita Deshmukh',
        openedAt: now.subtract(const Duration(minutes: 35)),
        createdOn: now.subtract(const Duration(minutes: 35)),
        items: [
          OrderItem(id: 'oi_a3_1', menuItemId: 'seed_m09', categoryId: 'mainCourse', name: item('seed_m09').name, price: item('seed_m09').price, quantity: 2, course: CourseType.mains, kdsStatus: KdsStatus.ready, firedAt: now.subtract(const Duration(minutes: 30)), expectedPrepTimeMinutes: 30),
          OrderItem(id: 'oi_a3_2', menuItemId: 'seed_m22', categoryId: 'alcohol', name: item('seed_m22').name, price: item('seed_m22').price, quantity: 2, course: CourseType.drinks, kdsStatus: KdsStatus.served, firedAt: now.subtract(const Duration(minutes: 32)), expectedPrepTimeMinutes: 5),
        ],
      ),
      Order(
        id: 'seed_ord_room_1',
        hotelId: hotelId,
        tableId: 'room_102',
        tableNumber: 'R102',
        roomId: 'seed_r102',
        bookingId: 'seed_bk1',
        status: OrderStatus.cooking,
        paxCount: 2,
        waiterName: 'Deepak Nair',
        customerId: 'seed_c1',
        guestName: 'Amit Patel',
        paymentStatus: PaymentStatus.toRoom,
        paymentMethod: PaymentMethod.billToRoom,
        orderNotes: 'Room service — extra cutlery',
        openedAt: now.subtract(const Duration(minutes: 15)),
        createdOn: now.subtract(const Duration(minutes: 15)),
        items: [
          OrderItem(id: 'oi_r1_1', menuItemId: 'seed_m11', categoryId: 'mainCourse', name: item('seed_m11').name, price: item('seed_m11').price, quantity: 1, course: CourseType.mains, kdsStatus: KdsStatus.preparing, firedAt: now.subtract(const Duration(minutes: 12)), expectedPrepTimeMinutes: 25),
          OrderItem(id: 'oi_r1_2', menuItemId: 'seed_m13', categoryId: 'dessert', name: item('seed_m13').name, price: item('seed_m13').price, quantity: 2, course: CourseType.desserts, kdsStatus: KdsStatus.pending, expectedPrepTimeMinutes: 6),
        ],
      ),
    ];

    final histSpecs = <(String id, String tableId, String tableCode, String custId, String custName, int daysAgo, PaymentStatus pStatus, PaymentMethod pMethod, String m1, int q1, String m2, int q2)>[
      ('seed_ord_h1', 'seed_t3', 'T3', 'seed_c1', 'Amit Patel', 1, PaymentStatus.paid, PaymentMethod.upi, 'seed_m06', 2, 'seed_m12', 4),
      ('seed_ord_h2', 'seed_t4', 'T4', 'seed_c2', 'Sneha Reddy', 2, PaymentStatus.paid, PaymentMethod.card, 'seed_m08', 1, 'seed_m10', 2),
      ('seed_ord_h3', 'seed_o1', 'O1', 'seed_c3', 'Rohan Kulkarni', 4, PaymentStatus.paid, PaymentMethod.cash, 'seed_m01', 2, 'seed_m21', 4),
      ('seed_ord_h4', 'seed_p1', 'P1', 'seed_c4', 'Kavita Deshmukh', 6, PaymentStatus.partiallyPaid, PaymentMethod.card, 'seed_m09', 3, 'seed_m23', 4),
      ('seed_ord_h5', 'seed_b1', 'B1', 'seed_c5', 'Siddharth Rao', 9, PaymentStatus.paid, PaymentMethod.upi, 'seed_m04', 1, 'seed_m24', 2),
      ('seed_ord_h6', 'seed_t5', 'T5', 'seed_c6', 'Nandini Iyer', 12, PaymentStatus.pending, PaymentMethod.cash, 'seed_m07', 2, 'seed_m14', 2),
      ('seed_ord_h7', 'seed_o2', 'O2', 'seed_c7', 'Harsh Vardhan', 16, PaymentStatus.paid, PaymentMethod.upi, 'seed_m11', 2, 'seed_m19', 2),
      ('seed_ord_h8', 'seed_t1', 'T1', 'seed_c8', 'Divya Menon', 21, PaymentStatus.paid, PaymentMethod.card, 'seed_m03', 1, 'seed_m20', 2),
    ];

    final histOrders = <Order>[];
    final bills = <Bill>[];
    for (final s in histSpecs) {
      final ts = now.subtract(Duration(days: s.$6));
      final i1 = item(s.$9);
      final i2 = item(s.$11);
      final ord = Order(
        id: s.$1,
        hotelId: hotelId,
        tableId: s.$2,
        tableNumber: s.$3,
        status: OrderStatus.served,
        paxCount: 2,
        waiterName: 'Karan Mehta',
        customerId: s.$4,
        guestName: s.$5,
        paymentStatus: s.$7,
        paymentMethod: s.$8,
        openedAt: ts,
        createdOn: ts,
        items: [
          OrderItem(id: '${s.$1}_1', menuItemId: i1.id, categoryId: i1.category.name, name: i1.name, price: i1.price, quantity: s.$10, kdsStatus: KdsStatus.served, expectedPrepTimeMinutes: i1.preparationTimeMinutes),
          OrderItem(id: '${s.$1}_2', menuItemId: i2.id, categoryId: i2.category.name, name: i2.name, price: i2.price, quantity: s.$12, kdsStatus: KdsStatus.served, expectedPrepTimeMinutes: i2.preparationTimeMinutes),
        ],
      );
      histOrders.add(ord);

      final sub = ord.totalPrice;
      final sc = sub * 0.10;
      final cgst = sub * 0.025;
      final sgst = sub * 0.025;
      final grand = sub + sc + cgst + sgst;
      final payments = s.$7 == PaymentStatus.paid
          ? [BillPayment(id: 'pay_${s.$1}', amount: grand, method: s.$8, timestamp: ts.add(const Duration(minutes: 45)))]
          : s.$7 == PaymentStatus.partiallyPaid
              ? [BillPayment(id: 'pay_${s.$1}', amount: (grand * 0.5).roundToDouble(), method: s.$8, timestamp: ts.add(const Duration(minutes: 40)))]
              : <BillPayment>[];

      bills.add(
        Bill(
          id: 'seed_bill_${s.$1.replaceFirst('seed_ord_', '')}',
          hotelId: hotelId,
          tableId: s.$2,
          orderIds: [s.$1],
          subTotal: sub,
          taxRuleId: 'gst_5',
          serviceChargeRuleId: 'sc_10',
          taxSummary: BillTaxSummary(
            subTotal: sub,
            serviceChargeAmount: sc,
            taxableAmount: sub,
            cgstAmount: cgst,
            sgstAmount: sgst,
            igstAmount: 0,
            totalDiscountAmount: 0,
            totalTax: cgst + sgst,
            grandTotal: grand,
          ),
          paymentStatus: s.$7,
          paymentMethod: s.$8,
          openedAt: ts,
          closedAt: s.$7 == PaymentStatus.paid ? ts.add(const Duration(minutes: 50)) : null,
          payments: payments,
          customerId: s.$4,
          createdOn: ts,
        ),
      );
    }

    await _putAll(_hotelDoc(hotelId).collection('orders'), [...activeOrders, ...histOrders]);
    await _putAll(_hotelDoc(hotelId).collection('bills'), bills);

    final folios = <RoomFolio>[
      RoomFolio(id: 'seed_folio_bk1', hotelId: hotelId, roomId: 'seed_r102', bookingId: 'seed_bk1', billIds: const [], totalAmount: 12600, paymentStatus: PaymentStatus.partiallyPaid, createdOn: now.subtract(const Duration(days: 1))),
      RoomFolio(id: 'seed_folio_bk2', hotelId: hotelId, roomId: 'seed_r201', bookingId: 'seed_bk2', billIds: const [], totalAmount: 17400, paymentStatus: PaymentStatus.partiallyPaid, createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('folios'), folios);
  }

  Future<void> _seedOperations(String hotelId, DateTime now) async {
    final checklists = <Checklist>[
      Checklist(id: 'seed_cl_opening', hotelId: hotelId, title: 'Restaurant Opening Checklist', description: 'Pre-shift kitchen & floor readiness', type: ChecklistType.general, status: ChecklistStatus.completed, assignedRole: UserRole.manager, dueDate: now, completedBy: 'seed_user_manager', recurrence: RecurrencePattern.daily, items: const [ChecklistItem(id: '1', task: 'Verify cash float', isCompleted: true), ChecklistItem(id: '2', task: 'Inspect POS & KDS tablets', isCompleted: true)], createdOn: now),
      Checklist(id: 'seed_cl_hk_f1', hotelId: hotelId, title: 'Floor 1 Housekeeping Round', description: 'Daily linen & sanitation check', type: ChecklistType.housekeeping, status: ChecklistStatus.inProgress, assignedRole: UserRole.housekeeping, dueDate: now.add(const Duration(hours: 3)), recurrence: RecurrencePattern.daily, items: const [ChecklistItem(id: '1', task: 'Clean Room 101', isCompleted: true), ChecklistItem(id: '2', task: 'Sanitize Room 103')], createdOn: now),
      Checklist(id: 'seed_cl_maint_hvac', hotelId: hotelId, title: 'HVAC & Generator Inspection', description: 'Weekly preventive check', type: ChecklistType.maintenance, status: ChecklistStatus.pending, assignedRole: UserRole.maintenance, dueDate: now.add(const Duration(days: 1)), recurrence: RecurrencePattern.weekly, items: const [ChecklistItem(id: '1', task: 'Test DG auto-switch'), ChecklistItem(id: '2', task: 'Clean lobby AC filters')], createdOn: now),
      Checklist(id: 'seed_cl_sec_night', hotelId: hotelId, title: 'Night Perimeter Security', description: 'Doors, CCTV & parking verification', type: ChecklistType.security, status: ChecklistStatus.pending, assignedRole: UserRole.security, dueDate: now.add(const Duration(hours: 8)), recurrence: RecurrencePattern.daily, items: const [ChecklistItem(id: '1', task: 'Verify all CCTV cameras online'), ChecklistItem(id: '2', task: 'Lock banquet back exit')], createdOn: now),
      Checklist(id: 'seed_cl_table_t5', hotelId: hotelId, title: 'Deep Clean Table T5', description: 'Post-billing turnover reset', type: ChecklistType.housekeeping, status: ChecklistStatus.overdue, assignedRole: UserRole.housekeeping, dueDate: now.subtract(const Duration(minutes: 20)), items: const [ChecklistItem(id: '1', task: 'Sanitize table & chairs'), ChecklistItem(id: '2', task: 'Restock cutlery & napkins')], createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('checklists'), checklists);

    final incidents = <Incident>[
      Incident(id: 'seed_inc_1', hotelId: hotelId, title: 'AC not cooling in Room 203', description: 'Compressor trip reported during inspection', reportedBy: 'seed_user_frontDesk', reportedByName: 'Riya Kapoor', timestamp: now.subtract(const Duration(hours: 5)), priority: IncidentPriority.high, status: IncidentStatus.inProgress, location: 'Room 203', assignedTo: 'seed_user_maintenance', assignedToName: 'Ramesh Yadav', createdOn: now),
      Incident(id: 'seed_inc_2', hotelId: hotelId, title: 'Minor spill near Bar Counter', description: 'Glass broken during rush hour; area cordoned', reportedBy: 'seed_user_waiter_1', reportedByName: 'Karan Mehta', timestamp: now.subtract(const Duration(hours: 2)), priority: IncidentPriority.low, status: IncidentStatus.resolved, location: 'Bar Area', assignedTo: 'seed_user_housekeeping_1', assignedToName: 'Sunita Devi', resolvedAt: now.subtract(const Duration(hours: 1)), resolutionNotes: 'Cleaned and dried safely', createdOn: now),
      Incident(id: 'seed_inc_3', hotelId: hotelId, title: 'Walk-in freezer temp spike', description: 'Temperature rose to -4°C; technician notified', reportedBy: 'seed_user_chef', reportedByName: 'Arjun Malhotra', timestamp: now.subtract(const Duration(minutes: 45)), priority: IncidentPriority.critical, status: IncidentStatus.open, location: 'Main Kitchen', assignedTo: 'seed_user_maintenance', assignedToName: 'Ramesh Yadav', createdOn: now),
      Incident(id: 'seed_inc_4', hotelId: hotelId, title: 'WiFi drop on Floor 2', description: 'Access point reboot needed near Room 201', reportedBy: 'seed_user_frontDesk', reportedByName: 'Riya Kapoor', timestamp: now.subtract(const Duration(hours: 1)), priority: IncidentPriority.medium, status: IncidentStatus.open, location: 'Floor 2', createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('incidents'), incidents);
  }

  Future<void> _seedEvents(String hotelId, DateTime now) async {
    final features = <HallFeature>[
      HallFeature(id: 'seed_hf_dj', hotelId: hotelId, name: 'DJ & Sound System', description: 'Concert-grade PA, mixer, and lighting', defaultPrice: 18000, isActive: true, createdOn: now),
      HallFeature(id: 'seed_hf_decor', hotelId: hotelId, name: 'Floral Stage Decor', description: 'Custom theme backdrop and table centerpieces', defaultPrice: 25000, isActive: true, createdOn: now),
      HallFeature(id: 'seed_hf_lighting', hotelId: hotelId, name: 'LED Mood Lighting', description: 'DMX uplighting, fairy canopy, and truss wash', defaultPrice: 14000, isActive: true, createdOn: now),
      HallFeature(id: 'seed_hf_av', hotelId: hotelId, name: 'HD Projector & Mics', description: '4K laser projector, lapel & cordless mics, screen', defaultPrice: 12000, isActive: true, createdOn: now),
      HallFeature(id: 'seed_hf_band', hotelId: hotelId, name: 'Live Band Setup', description: 'Stage risers, monitors, and acoustic mixing', defaultPrice: 35000, isActive: true, createdOn: now),
      HallFeature(id: 'seed_hf_photo', hotelId: hotelId, name: 'Photography & Videography', description: 'Candid photo team, drone & 4K highlight reel', defaultPrice: 28000, isActive: true, createdOn: now),
      HallFeature(id: 'seed_hf_jain', hotelId: hotelId, name: 'Jain / Veg Live Counter', description: 'Dedicated pure-veg & Jain chaat/tawa live station', defaultPrice: 22000, isActive: true, createdOn: now),
      HallFeature(id: 'seed_hf_valet', hotelId: hotelId, name: 'Valet Parking & Security', description: 'Uniformed valet team, barricading, and bouncers', defaultPrice: 10000, isActive: true, createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('hall_features'), features);

    final halls = <Hall>[
      Hall(
        id: 'seed_hall_grand',
        hotelId: hotelId,
        name: 'Grand Ballroom',
        capacity: 500,
        category: 'Banquet Hall',
        description: 'Pillarless luxury banquet hall with bridal suite & grand stage',
        includedEquipment: const ['DJ & Sound System', 'Floral Stage Decor', 'LED Mood Lighting', 'Stage Risers', 'Valet Parking & Security', 'AC & Power Backup'],
        featureIds: const ['seed_hf_dj', 'seed_hf_decor', 'seed_hf_lighting', 'seed_hf_band', 'seed_hf_photo', 'seed_hf_jain', 'seed_hf_valet'],
        isActive: true,
        createdOn: now,
      ),
      Hall(
        id: 'seed_hall_jade',
        hotelId: hotelId,
        name: 'Jade Banquet Hall',
        capacity: 250,
        category: 'Party Hall',
        description: 'Elegant chandelier banquet ideal for sangeet & receptions',
        includedEquipment: const ['DJ & Sound System', 'Party Decor', 'LED Mood Lighting', 'Jain / Veg Live Counter'],
        featureIds: const ['seed_hf_dj', 'seed_hf_decor', 'seed_hf_lighting', 'seed_hf_jain'],
        isActive: true,
        createdOn: now,
      ),
      Hall(
        id: 'seed_hall_emerald',
        hotelId: hotelId,
        name: 'Emerald Conference Room',
        capacity: 120,
        category: 'Conference Hall',
        description: 'Acoustic corporate hall with dual screens & break-out foyer',
        includedEquipment: const ['HD Projector & Mics', 'Dual Projection Screens', 'AC & Power Backup', 'High-Speed WiFi'],
        featureIds: const ['seed_hf_av', 'seed_hf_lighting', 'seed_hf_valet'],
        isActive: true,
        createdOn: now,
      ),
      Hall(
        id: 'seed_hall_rooftop',
        hotelId: hotelId,
        name: 'Rooftop Terrace Lawn',
        capacity: 300,
        category: 'Rooftop / Lawn',
        description: 'Open-air manicured lawn overlooking the Connaught Place skyline',
        includedEquipment: const ['LED Mood Lighting', 'Live Band Setup', 'Photography & Videography', 'Valet Parking & Security'],
        featureIds: const ['seed_hf_dj', 'seed_hf_lighting', 'seed_hf_band', 'seed_hf_photo', 'seed_hf_valet'],
        isActive: true,
        createdOn: now,
      ),
      Hall(
        id: 'seed_hall_ruby',
        hotelId: hotelId,
        name: 'Ruby Kitty Lounge',
        capacity: 60,
        category: 'Kitty Lounge',
        description: 'Intimate velvet lounge for kitty parties, showers & birthdays',
        includedEquipment: const ['DJ & Sound System', 'Floral Stage Decor', 'Jain / Veg Live Counter'],
        featureIds: const ['seed_hf_dj', 'seed_hf_decor', 'seed_hf_jain'],
        isActive: true,
        createdOn: now,
      ),
      Hall(
        id: 'seed_hall_board',
        hotelId: hotelId,
        name: 'Executive Boardroom',
        capacity: 24,
        category: 'Executive Boardroom',
        description: 'Mahogany boardroom with video conferencing & pantry service',
        includedEquipment: const ['HD Projector & Mics', 'Video Conferencing System', 'AC & Power Backup'],
        featureIds: const ['seed_hf_av'],
        isActive: true,
        createdOn: now,
      ),
    ];
    await _putAll(_hotelDoc(hotelId).collection('halls'), halls);

    final eventTaxes = <TaxRule>[
      TaxRule(id: 'seed_etax_18', hotelId: hotelId, name: 'Event GST 18%', cgstPercent: 9.0, sgstPercent: 9.0, createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('event_taxes'), eventTaxes);

    final events = <PrivateEvent>[
      PrivateEvent(
        id: 'seed_evt_1',
        hotelId: hotelId,
        name: 'Sharma Wedding & Sangeet',
        guestName: 'Rahul Sharma',
        guestPhone: '+919900112233',
        date: now.add(const Duration(days: 12)),
        startTime: '18:00',
        endTime: '23:30',
        hallIds: const ['seed_hall_grand'],
        menuItemIds: const ['seed_m01', 'seed_m06', 'seed_m07', 'seed_m13', 'seed_m25'],
        expectedPax: 380,
        status: EventStatus.confirmed,
        pricing: const EventPricing(category: PricingCategory.perPax, perPaxRate: 1650, taxRuleId: 'seed_etax_18'),
        advancePayment: 250000,
        eventType: 'Wedding / Sangeet',
        foodSource: 'inHouse',
        foodNotes: 'Separate pure Jain counter; 4 live chaat stations',
        seatingLayout: 'Round Tables + Dance Floor',
        customAddOns: const ['Bride & Groom Entry Cold Pyro', 'Dhol Players (2)'],
        featureSelections: const [
          EventFeatureSelection(featureId: 'seed_hf_dj', isSelected: true, arrangement: 'management'),
          EventFeatureSelection(featureId: 'seed_hf_decor', isSelected: true, arrangement: 'management'),
          EventFeatureSelection(featureId: 'seed_hf_jain', isSelected: true, arrangement: 'management'),
        ],
        createdOn: now,
      ),
      PrivateEvent(
        id: 'seed_evt_2',
        hotelId: hotelId,
        name: 'FinTech Q4 Corporate Conference',
        guestName: 'Meera Krishnan',
        guestPhone: '+919900112244',
        date: now.add(const Duration(days: 5)),
        startTime: '09:30',
        endTime: '17:30',
        hallIds: const ['seed_hall_emerald'],
        menuItemIds: const ['seed_m03', 'seed_m18', 'seed_m20', 'seed_m28'],
        expectedPax: 95,
        status: EventStatus.confirmed,
        pricing: const EventPricing(category: PricingCategory.package, basePrice: 145000, taxRuleId: 'seed_etax_18'),
        advancePayment: 50000,
        eventType: 'Corporate Conference',
        foodSource: 'mixed',
        foodNotes: 'In-house tea/lunch buffet; boxed evening snacks from client bakery',
        seatingLayout: 'Theatre Style',
        customAddOns: const ['Registration Desk & Lanyards', 'High-Speed WiFi Voucher'],
        featureSelections: const [
          EventFeatureSelection(featureId: 'seed_hf_av', isSelected: true, arrangement: 'management'),
          EventFeatureSelection(featureId: 'seed_hf_valet', isSelected: true, arrangement: 'management'),
        ],
        createdOn: now,
      ),
      PrivateEvent(
        id: 'seed_evt_3',
        hotelId: hotelId,
        name: 'South Delhi Ladies Kitty Party',
        guestName: 'Poonam Bhatia',
        guestPhone: '+919900112255',
        date: now.add(const Duration(days: 2)),
        startTime: '13:00',
        endTime: '17:00',
        hallIds: const ['seed_hall_ruby'],
        menuItemIds: const ['seed_m25', 'seed_m27', 'seed_m14', 'seed_m33', 'seed_m34'],
        expectedPax: 42,
        status: EventStatus.live,
        pricing: const EventPricing(category: PricingCategory.perPax, perPaxRate: 950, taxRuleId: 'seed_etax_18'),
        advancePayment: 20000,
        eventType: 'Ladies Kitty Party',
        foodSource: 'inHouse',
        foodNotes: '100% vegetarian high-tea menu with no onion-garlic option',
        seatingLayout: 'Cluster / Lounge Seating',
        customAddOns: const ['Tambola & Anchor Host', 'Floral Photo Booth'],
        featureSelections: const [
          EventFeatureSelection(featureId: 'seed_hf_decor', isSelected: true, arrangement: 'management'),
        ],
        createdOn: now.subtract(const Duration(days: 3)),
      ),
      PrivateEvent(
        id: 'seed_evt_4',
        hotelId: hotelId,
        name: 'Aarav\'s 50th Birthday Celebration',
        guestName: 'Rajiv Malhotra',
        guestPhone: '+919900112266',
        date: now.add(const Duration(days: 18)),
        startTime: '19:30',
        endTime: '23:30',
        hallIds: const ['seed_hall_rooftop'],
        menuItemIds: const [],
        expectedPax: 140,
        status: EventStatus.draft,
        pricing: const EventPricing(category: PricingCategory.package, basePrice: 120000, taxRuleId: 'seed_etax_18'),
        advancePayment: 30000,
        eventType: 'Birthday Celebration',
        foodSource: 'outside',
        foodNotes: 'Client bringing certified outside caterer; hotel provides crockery & service staff',
        seatingLayout: 'Cocktail High-Tops + Buffet Line',
        customAddOns: const ['Custom Cake Table Setup', 'Acoustic Saxophonist'],
        featureSelections: const [
          EventFeatureSelection(featureId: 'seed_hf_dj', isSelected: true, arrangement: 'customer'),
          EventFeatureSelection(featureId: 'seed_hf_lighting', isSelected: true, arrangement: 'management'),
        ],
        createdOn: now,
      ),
      PrivateEvent(
        id: 'seed_evt_5',
        hotelId: hotelId,
        name: 'Kapoor-Mehta Engagement Ceremony',
        guestName: 'Sanjay Kapoor',
        guestPhone: '+919900112277',
        date: now.subtract(const Duration(days: 6)),
        startTime: '19:00',
        endTime: '23:00',
        hallIds: const ['seed_hall_jade'],
        menuItemIds: const [],
        expectedPax: 210,
        status: EventStatus.closed,
        pricing: const EventPricing(category: PricingCategory.package, basePrice: 210000, taxRuleId: 'seed_etax_18'),
        advancePayment: 210000,
        eventType: 'Engagement Ceremony',
        foodSource: 'none',
        foodNotes: 'Venue-only booking; no catering required',
        seatingLayout: 'U-Shape Stage View',
        customAddOns: const ['Ring Ceremony Pedestal', 'Red Carpet Entrance'],
        featureSelections: const [
          EventFeatureSelection(featureId: 'seed_hf_photo', isSelected: true, arrangement: 'management'),
          EventFeatureSelection(featureId: 'seed_hf_decor', isSelected: true, arrangement: 'management'),
        ],
        createdOn: now.subtract(const Duration(days: 20)),
      ),
    ];
    await _putAll(_hotelDoc(hotelId).collection('events'), events);

    final eventPos = <EventPO>[
      EventPO(id: 'seed_epo_1', hotelId: hotelId, eventId: 'seed_evt_1', vendorId: 'seed_v4', description: 'Floral mandap & lighting rental', cost: 42000, isPaid: false, isPassedToCustomer: true, createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('event_pos'), eventPos);

    final eventStaff = <EventStaffAssignment>[
      EventStaffAssignment(id: 'seed_estaff_1', hotelId: hotelId, eventId: 'seed_evt_1', managerId: 'seed_user_manager', staffIds: const ['seed_user_waiter_1', 'seed_user_waiter_2', 'seed_user_security'], createdOn: now),
    ];
    await _putAll(_hotelDoc(hotelId).collection('event_staff'), eventStaff);

    final eventIncidents = <EventIncident>[
      EventIncident(id: 'seed_einc_1', hotelId: hotelId, eventId: 'seed_evt_5', title: 'Broken crystal wine glasses (6)', description: 'Accidental damage during toast', timestamp: now.subtract(const Duration(days: 6)), reportedBy: 'seed_user_waiter_1', financialImpact: 3600, isResolved: true, createdOn: now.subtract(const Duration(days: 6))),
    ];
    await _putAll(_hotelDoc(hotelId).collection('event_incidents'), eventIncidents);
  }

  /// Writes seed audit logs to ROOT `audit_logs` (matching DatabaseAudit).
  Future<void> _seedAuditLogs(String hotelId, DateTime now) async {
    final entries = <(AuditLog log, String entity, String userName)>[
      (AuditLog(id: 'seed_audit_1', actionType: AuditAction.create.name, performedBy: 'seed_user_waiter_1', performedByRole: UserRole.waiter.name, hotelId: hotelId, timestamp: now.subtract(const Duration(minutes: 28)), description: 'Fired rush order KOT for Table T2 (Sneha Reddy)'), 'order', 'Karan Mehta'),
      (AuditLog(id: 'seed_audit_2', actionType: AuditAction.createPO.name, performedBy: 'seed_user_manager', performedByRole: UserRole.manager.name, hotelId: hotelId, timestamp: now.subtract(const Duration(hours: 6)), description: 'Created PO-2026-001 (Paneer & Fresh Cream) pending owner approval'), 'inventory', 'Ananya Verma'),
      (AuditLog(id: 'seed_audit_3', actionType: AuditAction.statusChange.name, performedBy: 'seed_user_maintenance', performedByRole: UserRole.maintenance.name, hotelId: hotelId, timestamp: now.subtract(const Duration(hours: 5)), description: 'Marked Room 203 as Maintenance due to AC compressor trip'), 'room', 'Ramesh Yadav'),
      (AuditLog(id: 'seed_audit_4', actionType: AuditAction.checkIn.name, performedBy: 'seed_user_frontDesk', performedByRole: UserRole.frontDesk.name, hotelId: hotelId, timestamp: now.subtract(const Duration(hours: 3)), description: 'Checked in Kavita Deshmukh to Deluxe Room 201'), 'booking', 'Riya Kapoor'),
      (AuditLog(id: 'seed_audit_5', actionType: AuditAction.complete.name, performedBy: 'seed_user_manager', performedByRole: UserRole.manager.name, hotelId: hotelId, timestamp: now.subtract(const Duration(hours: 8)), description: 'Completed Restaurant Opening Checklist for morning shift'), 'checklists', 'Ananya Verma'),
      (AuditLog(id: 'seed_audit_6', actionType: AuditAction.roleChange.name, performedBy: 'seed_user_owner', performedByRole: UserRole.owner.name, targetUserId: 'seed_user_waiter_2', hotelId: hotelId, timestamp: now.subtract(const Duration(days: 1)), description: 'Updated shift assignment for Deepak Nair to Garden Deck'), 'user', 'Vikram Singhania'),
      (AuditLog(id: 'seed_audit_7', actionType: AuditAction.approve.name, performedBy: 'seed_user_owner', performedByRole: UserRole.owner.name, hotelId: hotelId, timestamp: now.subtract(const Duration(hours: 10)), description: 'Confirmed Sharma Wedding & Sangeet (380 pax, Grand Ballroom)'), 'events', 'Vikram Singhania'),
      (AuditLog(id: 'seed_audit_8', actionType: AuditAction.update.name, performedBy: 'seed_user_manager', performedByRole: UserRole.manager.name, hotelId: hotelId, timestamp: now.subtract(const Duration(days: 2)), description: 'Updated capacity & lighting package for Rooftop Terrace Lawn'), 'hall', 'Ananya Verma'),
    ];
    for (final (log, entity, userName) in entries) {
      await _put(firestore.collection('audit_logs').doc(log.id), {
        ...log.toJson(),
        'entity': entity,
        'userName': userName,
        'hotelId': hotelId,
      });
    }
  }
}
