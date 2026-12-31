#!/usr/bin/env node
/**
 * Idempotent Firestore showcase seeder for sargon_app (Firebase Admin SDK).
 *
 * Usage:
 *   node scripts/seed_firestore.js --hotel=persona_hotel --dry-run
 *   node scripts/seed_firestore.js --hotel=persona_hotel
 *
 * Requires GOOGLE_APPLICATION_CREDENTIALS or Application Default Credentials
 * pointing at the target Firebase project (e.g. sargon-25f65).
 */

const args = process.argv.slice(2);
const hotelArg = args.find((a) => a.startsWith('--hotel='));
const hotelId = hotelArg ? hotelArg.split('=')[1].trim() : 'persona_hotel';
const isDryRun = args.includes('--dry-run');

if (!hotelId) {
  console.error('Error: --hotel=<id> cannot be empty.');
  process.exit(1);
}

const now = new Date();
const iso = (offsetMs = 0) => new Date(now.getTime() + offsetMs).toISOString();
const daysAgo = (d) => iso(-d * 86400000);
const hoursAgo = (h) => iso(-h * 3600000);
const minsAgo = (m) => iso(-m * 60000);
const daysAhead = (d) => iso(d * 86400000);
const hoursAhead = (h) => iso(h * 3600000);

const base = (id) => ({ id, hotelId, isDeleted: false, isSeed: true, createdOn: iso() });

function buildDataset() {
  const hotelDoc = {
    ...base(hotelId),
    name: 'Sargon Grand Hotel & Kitchen',
    address: '42 Connaught Place, New Delhi 110001',
    phoneNumber: '+911140001234',
    email: 'reservations@sargongrand.in',
    website: 'https://sargongrand.in',
    taxId: '07AABCS1429B1Z5',
    ownerIds: ['seed_user_owner'],
    status: 'active',
    isChannelManagerEnabled: false,
    enabledFeatures: [
      'dashboard', 'floorView', 'staff', 'customers', 'rooms', 'events',
      'inventory', 'orders', 'kds', 'orderHistory', 'checklists', 'attendance',
      'incidents', 'performance', 'auditLogs', 'offers', 'loyalty',
    ],
    createdBy: 'system',
  };

  const settings = [{ ...base('config'), requiresPOApproval: true, createdBy: 'system' }];

  const taxRules = [
    { ...base('gst_5'), name: 'GST 5% (F&B)', cgstPercent: 2.5, sgstPercent: 2.5, igstPercent: 0, isActive: true },
    { ...base('gst_12'), name: 'GST 12% (Rooms)', cgstPercent: 6.0, sgstPercent: 6.0, igstPercent: 0, isActive: true },
    { ...base('gst_18'), name: 'GST 18% (Events)', cgstPercent: 9.0, sgstPercent: 9.0, igstPercent: 0, isActive: true },
  ];

  const serviceChargeRules = [
    { ...base('sc_10'), name: 'Service Charge 10%', percent: 10.0, isOptional: true, isActive: true },
  ];

  const users = [
    ['seed_user_owner', 'owner@sargon.com', 'Vikram Singhania', '+919810000001', 'owner', 'monthlySalary', null, 150000],
    ['seed_user_manager', 'manager@sargon.com', 'Ananya Verma', '+919810000002', 'manager', 'monthlySalary', null, 75000],
    ['seed_user_frontDesk', 'frontdesk@sargon.com', 'Riya Kapoor', '+919810000003', 'frontDesk', 'monthlySalary', null, 35000],
    ['seed_user_chef', 'chef@sargon.com', 'Arjun Malhotra', '+919810000004', 'chef', 'monthlySalary', null, 68000],
    ['seed_user_waiter_1', 'waiter@sargon.com', 'Karan Mehta', '+919810000005', 'waiter', 'dailyWage', 750, null],
    ['seed_user_waiter_2', 'waiter2@sargon.com', 'Deepak Nair', '+919810000006', 'waiter', 'dailyWage', 700, null],
    ['seed_user_housekeeping_1', 'housekeeping@sargon.com', 'Sunita Devi', '+919810000007', 'housekeeping', 'dailyWage', 650, null],
    ['seed_user_housekeeping_2', 'housekeeping2@sargon.com', 'Meena Kumari', '+919810000008', 'housekeeping', 'dailyWage', 650, null],
    ['seed_user_maintenance', 'maintenance@sargon.com', 'Ramesh Yadav', '+919810000009', 'maintenance', 'monthlySalary', null, 28000],
    ['seed_user_security', 'security@sargon.com', 'Suresh Thakur', '+919810000010', 'security', 'monthlySalary', null, 24000],
    ['seed_user_staff', 'staff@sargon.com', 'Pooja Joshi', '+919810000011', 'staff', 'monthlySalary', null, 22000],
  ].map(([id, email, name, phoneNumber, role, paymentType, dailyWage, monthlySalary]) => ({
    ...base(id),
    email,
    name,
    phoneNumber,
    role,
    status: 'active',
    hotelIds: [hotelId],
    paymentType,
    dailyWage,
    monthlySalary,
    _schemaVersion: 1,
  }));

  const tables = [
    ['seed_t1', 'Indoor Window 1', 'T1', 4, ['seed_t2'], 'occupied', false],
    ['seed_t2', 'Indoor Window 2', 'T2', 4, ['seed_t1', 'seed_t3'], 'occupied', false],
    ['seed_t3', 'Indoor Center 3', 'T3', 6, ['seed_t2', 'seed_t6'], 'available', false],
    ['seed_t4', 'Indoor Booth 4', 'T4', 4, [], 'billed', false],
    ['seed_t5', 'Indoor Couple 5', 'T5', 2, [], 'cleaning', false],
    ['seed_t6', 'Indoor Family 6', 'T6', 8, ['seed_t3'], 'available', false],
    ['seed_o1', 'Outdoor Patio 1', 'O1', 4, ['seed_o2'], 'available', false],
    ['seed_o2', 'Outdoor Patio 2', 'O2', 4, ['seed_o1'], 'reserved', false],
    ['seed_o3', 'Garden Deck 3', 'O3', 6, ['seed_o4'], 'occupied', false],
    ['seed_o4', 'Garden Cabana 4', 'O4', 6, ['seed_o3'], 'available', false],
    ['seed_b1', 'Bar Counter 1', 'B1', 2, [], 'available', true],
    ['seed_b2', 'Bar High-Top 2', 'B2', 4, [], 'occupied', true],
    ['seed_b3', 'Bar Lounge 3', 'B3', 4, [], 'reserved', true],
    ['seed_p1', 'Private Dining A', 'P1', 10, ['seed_p2'], 'reserved', false],
    ['seed_p2', 'Private Dining B', 'P2', 12, ['seed_p1', 'seed_p3'], 'available', false],
    ['seed_p3', 'Private Heritage Suite C', 'P3', 16, ['seed_p2'], 'cleaning', false],
  ].map(([id, name, tableCode, maxCapacity, joinableTableIds, status, isBarTable]) => ({
    ...base(id), name, tableCode, minCapacity: 1, maxCapacity, joinableTableIds, status, isBarTable, isActive: true,
  }));

  const rooms = [
    ['seed_r101', '101', 'single', 'available', 2800, 1, 1, ['WiFi', 'AC', 'TV']],
    ['seed_r102', '102', 'double', 'occupied', 4200, 1, 2, ['WiFi', 'AC', 'TV', 'Mini Bar']],
    ['seed_r103', '103', 'double', 'cleaning', 4200, 1, 2, ['WiFi', 'AC', 'TV']],
    ['seed_r201', '201', 'deluxe', 'occupied', 5800, 2, 3, ['WiFi', 'AC', 'Smart TV', 'Mini Bar', 'Balcony']],
    ['seed_r202', '202', 'deluxe', 'reserved', 5800, 2, 3, ['WiFi', 'AC', 'Smart TV', 'Mini Bar']],
    ['seed_r203', '203', 'single', 'maintenance', 2800, 2, 1, ['WiFi', 'AC', 'TV']],
    ['seed_r301', '301', 'suite', 'available', 9500, 3, 4, ['WiFi', 'AC', 'Smart TV', 'Mini Bar', 'Jacuzzi', 'Lounge']],
    ['seed_r302', '302', 'suite', 'available', 11000, 3, 4, ['WiFi', 'AC', 'Smart TV', 'Mini Bar', 'Jacuzzi', 'Butler']],
  ].map(([id, roomNumber, type, status, pricePerNight, floor, capacity, amenities]) => ({
    ...base(id), roomNumber, type, status, pricePerNight, floor, capacity, amenities, _schemaVersion: 1,
  }));

  const INV = {
    chicken: { inventoryItemId: 'seed_inv01', name: 'Chicken Breast', unit: 'kg' },
    paneer: { inventoryItemId: 'seed_inv02', name: 'Paneer', unit: 'kg' },
    rice: { inventoryItemId: 'seed_inv03', name: 'Basmati Rice', unit: 'kg' },
    oil: { inventoryItemId: 'seed_inv04', name: 'Cooking Oil', unit: 'liters' },
    cream: { inventoryItemId: 'seed_inv05', name: 'Fresh Cream', unit: 'liters' },
    butter: { inventoryItemId: 'seed_inv06', name: 'Butter', unit: 'kg' },
    tomatoes: { inventoryItemId: 'seed_inv07', name: 'Tomatoes', unit: 'kg' },
    onions: { inventoryItemId: 'seed_inv08', name: 'Onions', unit: 'kg' },
    beer: { inventoryItemId: 'seed_inv09', name: 'Kingfisher Ultra Cases', unit: 'bottles' },
    tonic: { inventoryItemId: 'seed_inv10', name: 'Tonic Water', unit: 'bottles' },
    wine: { inventoryItemId: 'seed_inv11', name: 'Sula Shiraz Bottles', unit: 'bottles' },
    espresso: { inventoryItemId: 'seed_inv12', name: 'Espresso Beans', unit: 'kg' },
  };
  const ing = (key, quantity) => ({ ...INV[key], quantity });
  const RECIPES = {
    seed_m01: [ing('paneer', 0.2), ing('oil', 0.03), ing('onions', 0.08), ing('tomatoes', 0.05)],
    seed_m02: [ing('chicken', 0.22), ing('cream', 0.06), ing('butter', 0.02)],
    seed_m03: [ing('oil', 0.04), ing('onions', 0.06), ing('tomatoes', 0.04)],
    seed_m04: [ing('oil', 0.06), ing('onions', 0.05), ing('tomatoes', 0.04)],
    seed_m05: [ing('butter', 0.02), ing('tomatoes', 0.06), ing('onions', 0.04)],
    seed_m06: [ing('chicken', 0.25), ing('tomatoes', 0.15), ing('cream', 0.06), ing('butter', 0.04)],
    seed_m07: [ing('butter', 0.04), ing('cream', 0.05), ing('tomatoes', 0.1), ing('onions', 0.05)],
    seed_m08: [ing('paneer', 0.2), ing('tomatoes', 0.14), ing('onions', 0.08), ing('cream', 0.05)],
    seed_m09: [ing('onions', 0.12), ing('tomatoes', 0.1), ing('oil', 0.04), ing('butter', 0.02)],
    seed_m10: [ing('rice', 0.18), ing('onions', 0.08), ing('tomatoes', 0.06), ing('oil', 0.03)],
    seed_m11: [ing('chicken', 0.22), ing('rice', 0.18), ing('onions', 0.08), ing('oil', 0.03)],
    seed_m12: [ing('butter', 0.02), ing('oil', 0.01)],
    seed_m13: [ing('cream', 0.04), ing('butter', 0.015)],
    seed_m14: [ing('paneer', 0.1), ing('cream', 0.08)],
    seed_m15: [ing('butter', 0.03), ing('cream', 0.04)],
    seed_m16: [ing('cream', 0.08), ing('butter', 0.01)],
    seed_m17: [ing('tonic', 0.5)],
    seed_m18: [ing('cream', 0.03)],
    seed_m19: [ing('tonic', 0.5)],
    seed_m20: [ing('espresso', 0.02), ing('cream', 0.05)],
    seed_m21: [ing('beer', 1)],
    seed_m22: [ing('tonic', 0.25)],
    seed_m23: [ing('wine', 0.2)],
    seed_m24: [ing('tonic', 1)],
    seed_m25: [ing('paneer', 0.06), ing('onions', 0.05), ing('oil', 0.04)],
    seed_m26: [ing('butter', 0.03), ing('oil', 0.02), ing('onions', 0.05)],
    seed_m27: [ing('paneer', 0.08), ing('cream', 0.03), ing('oil', 0.03)],
    seed_m28: [ing('paneer', 0.18), ing('tomatoes', 0.08), ing('onions', 0.06), ing('cream', 0.04)],
    seed_m29: [ing('paneer', 0.15), ing('cream', 0.06), ing('butter', 0.03), ing('tomatoes', 0.1)],
    seed_m30: [ing('tomatoes', 0.12), ing('onions', 0.08), ing('oil', 0.04)],
    seed_m31: [ing('butter', 0.03), ing('cream', 0.05)],
    seed_m32: [ing('cream', 0.06), ing('butter', 0.025)],
    seed_m33: [ing('cream', 0.05)],
    seed_m34: [ing('tonic', 0.5)],
    seed_m35: [ing('tonic', 0.25)],
    seed_m36: [ing('tonic', 0.5)],
  };

  const menuItems = [
    ['seed_m01', 'Paneer Tikka', 'Char-grilled cottage cheese in spiced yogurt', 340, 'starter', 'veg', 18, 'https://images.unsplash.com/photo-1567188040759-fb8a883dc6d8?auto=format&fit=crop&w=600&q=80'],
    ['seed_m02', 'Chicken Malai Kebab', 'Creamy grilled chicken skewers with mint chutney', 420, 'starter', 'nonVeg', 20, 'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?auto=format&fit=crop&w=600&q=80'],
    ['seed_m03', 'Crispy Corn Salt & Pepper', 'Wok-tossed sweet corn with scallions and chilli', 280, 'starter', 'veg', 12, 'https://images.unsplash.com/photo-1541592106381-b31e9677c0e5?auto=format&fit=crop&w=600&q=80'],
    ['seed_m04', 'Amritsari Fish Fry', 'Carom-seeded crispy fish fillets', 480, 'starter', 'nonVeg', 18, 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?auto=format&fit=crop&w=600&q=80'],
    ['seed_m05', 'Masala Egg Bruschetta', 'Spiced scrambled egg on sourdough toast', 260, 'starter', 'eggiterian', 10, 'https://images.unsplash.com/photo-1525351484163-7529414344d8?auto=format&fit=crop&w=600&q=80'],
    ['seed_m06', 'Butter Chicken', 'Tandoori chicken simmered in rich tomato makhani', 490, 'mainCourse', 'nonVeg', 25, 'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?auto=format&fit=crop&w=600&q=80'],
    ['seed_m07', 'Dal Makhani', 'Slow-cooked black lentils finished with cream', 360, 'mainCourse', 'veg', 15, 'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=600&q=80'],
    ['seed_m08', 'Paneer Lababdar', 'Cottage cheese cubes in velvety onion-tomato gravy', 390, 'mainCourse', 'veg', 20, 'https://images.unsplash.com/photo-1631452180519-c014fe946bc7?auto=format&fit=crop&w=600&q=80'],
    ['seed_m09', 'Mutton Rogan Josh', 'Kashmiri braised lamb curry with aromatic spices', 620, 'mainCourse', 'nonVeg', 30, 'https://images.unsplash.com/photo-1585937421612-70a008356fbe?auto=format&fit=crop&w=600&q=80'],
    ['seed_m10', 'Hyderabadi Veg Biryani', 'Saffron basmati rice layered with vegetables', 380, 'mainCourse', 'veg', 22, 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?auto=format&fit=crop&w=600&q=80'],
    ['seed_m11', 'Chicken Dum Biryani', 'Fragrant slow-cooked chicken and basmati rice', 460, 'mainCourse', 'nonVeg', 25, 'https://images.unsplash.com/photo-1589302168068-964664d93dc0?auto=format&fit=crop&w=600&q=80'],
    ['seed_m12', 'Garlic Butter Naan', 'Tandoor-baked leavened flatbread with garlic butter', 95, 'mainCourse', 'veg', 8, 'https://images.unsplash.com/photo-1601050690597-df0568f70950?auto=format&fit=crop&w=600&q=80'],
    ['seed_m13', 'Gulab Jamun', 'Warm milk dumplings in cardamom rose syrup', 180, 'dessert', 'veg', 6, 'https://images.unsplash.com/photo-1666190092159-3171cf0fbb12?auto=format&fit=crop&w=600&q=80'],
    ['seed_m14', 'Rasmalai', 'Saffron milk-soaked paneer medallions', 220, 'dessert', 'veg', 5, 'https://images.unsplash.com/photo-1571115177098-24ec42ed204d?auto=format&fit=crop&w=600&q=80'],
    ['seed_m15', 'Warm Chocolate Brownie', 'Fudgy walnut brownie with vanilla gelato', 280, 'dessert', 'eggiterian', 10, 'https://images.unsplash.com/photo-1606313564200-e75d5e30476c?auto=format&fit=crop&w=600&q=80'],
    ['seed_m16', 'Mango Kulfi', 'Traditional Alphonso mango frozen dessert', 200, 'dessert', 'veg', 4, 'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=600&q=80'],
    ['seed_m17', 'Fresh Lime Soda', 'Chilled sweet, salted, or mixed lime soda', 110, 'drink', 'veg', 4, 'https://images.unsplash.com/photo-1513558161293-cdaf765ed2fd?auto=format&fit=crop&w=600&q=80'],
    ['seed_m18', 'Masala Chai', 'Spiced Assam tea brewed with ginger and cardamom', 90, 'drink', 'veg', 6, 'https://images.unsplash.com/photo-1544787219-7f47ccb76574?auto=format&fit=crop&w=600&q=80'],
    ['seed_m19', 'Virgin Mojito', 'Muddled fresh mint, lime, and sparkling soda', 190, 'drink', 'veg', 5, 'https://images.unsplash.com/photo-1551538827-9c037cb4f32a?auto=format&fit=crop&w=600&q=80'],
    ['seed_m20', 'Cold Coffee', 'Creamy iced espresso blended with milk', 210, 'drink', 'veg', 5, 'https://images.unsplash.com/photo-1461023058943-07fcbe16d735?auto=format&fit=crop&w=600&q=80'],
    ['seed_m21', 'Kingfisher Ultra', '330ml chilled lager bottle', 260, 'alcohol', 'veg', 2, 'https://images.unsplash.com/photo-1608270586620-248524c67de9?auto=format&fit=crop&w=600&q=80'],
    ['seed_m22', 'Old Fashioned', 'Bourbon stirred with bitters and orange peel', 540, 'alcohol', 'veg', 5, 'https://images.unsplash.com/photo-1470337458703-46ad1756a187?auto=format&fit=crop&w=600&q=80'],
    ['seed_m23', 'Sula Shiraz Red Wine', '150ml glass of Indian reserve red wine', 480, 'alcohol', 'veg', 2, 'https://images.unsplash.com/photo-1510812431401-41d2bd2722f3?auto=format&fit=crop&w=600&q=80'],
    ['seed_m24', "Hendrick's Gin & Tonic", 'Cucumber-infused gin with botanical tonic', 620, 'alcohol', 'veg', 4, 'https://images.unsplash.com/photo-1514362545857-3bc16c4c7d1b?auto=format&fit=crop&w=600&q=80'],
    ['seed_m25', 'Hara Bhara Kebab', 'Spinach, peas, and potato patties stuffed with cheese', 290, 'starter', 'veg', 14, 'https://images.unsplash.com/photo-1601050690117-94f5f6fa8bd7?auto=format&fit=crop&w=600&q=80'],
    ['seed_m26', 'Tandoori Prawns', 'Jumbo tiger prawns marinated in ajwain and Kashmiri chilli', 680, 'starter', 'nonVeg', 20, 'https://images.unsplash.com/photo-1565680018434-b513d5e5fd47?auto=format&fit=crop&w=600&q=80'],
    ['seed_m27', 'Dahi Ke Kebab', 'Melt-in-mouth hung curd medallions with cardamom', 320, 'starter', 'veg', 15, 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=600&q=80'],
    ['seed_m28', 'Palak Paneer', 'Fresh spinach puree simmered with malai paneer cubes', 370, 'mainCourse', 'veg', 18, 'https://images.unsplash.com/photo-1618449840665-9ed506d73a34?auto=format&fit=crop&w=600&q=80'],
    ['seed_m29', 'Malai Kofta', 'Cottage cheese dumplings in rich cashew saffron gravy', 410, 'mainCourse', 'veg', 22, 'https://images.unsplash.com/photo-1565557623262-b51c2513a641?auto=format&fit=crop&w=600&q=80'],
    ['seed_m30', 'Goan Fish Curry', 'Coastal coconut and kokum tangy fish curry', 560, 'mainCourse', 'nonVeg', 24, 'https://images.unsplash.com/photo-1626777552726-4a6b54c97e46?auto=format&fit=crop&w=600&q=80'],
    ['seed_m31', 'Gajar Ka Halwa', 'Slow-cooked red carrot pudding with khoya and nuts', 210, 'dessert', 'veg', 8, 'https://images.unsplash.com/photo-1551024601-bec78aea704b?auto=format&fit=crop&w=600&q=80'],
    ['seed_m32', 'Shahi Tukda', 'Crisp saffron bread layered with rabri and pistachios', 240, 'dessert', 'veg', 6, 'https://images.unsplash.com/photo-1551024506-0bccd828d307?auto=format&fit=crop&w=600&q=80'],
    ['seed_m33', 'Sweet Mango Lassi', 'Thick churned yogurt blended with Alphonso mango', 150, 'drink', 'veg', 4, 'https://images.unsplash.com/photo-1546173159-315724a31696?auto=format&fit=crop&w=600&q=80'],
    ['seed_m34', 'Aam Panna Cooler', 'Raw mango cooler with roasted cumin and black salt', 130, 'drink', 'veg', 4, 'https://images.unsplash.com/photo-1536935338788-846bb9981813?auto=format&fit=crop&w=600&q=80'],
    ['seed_m35', 'Amrut Single Malt', '60ml neat or on the rocks Indian single malt', 850, 'alcohol', 'veg', 2, 'https://images.unsplash.com/photo-1527281400683-1aae777175f8?auto=format&fit=crop&w=600&q=80'],
    ['seed_m36', 'Spicy Guava Margarita', 'Tequila shaken with pink guava and chilli salt rim', 560, 'alcohol', 'veg', 5, 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?auto=format&fit=crop&w=600&q=80'],
  ].map(([id, name, description, price, category, dietaryType, preparationTimeMinutes, imageUrl]) => ({
    ...base(id), name, description, price, category, imageUrl, isAvailable: true, dietaryType, preparationTimeMinutes,
    recipe: RECIPES[id],
  }));
  const menuById = Object.fromEntries(menuItems.map((m) => [m.id, m]));

  const vendors = [
    ['seed_v1', 'Fresh Farms Produce', 'vegetables', 'Rajesh Kumar', '+919876500101', 'rajesh@freshfarms.in', 'net15', true, '07AABCF1234A1Z1'],
    ['seed_v2', 'Capital Dairy Co.', 'dairy', 'Neha Gupta', '+919876500102', 'orders@capitaldairy.in', 'net7', true, '07AABCC5678B1Z2'],
    ['seed_v3', 'Metro Beverages', 'beverages', 'Priya Sharma', '+919876500103', 'sales@metrobev.in', 'net30', false, null],
    ['seed_v4', 'Apex Hospitality Supplies', 'housekeeping', 'Sandeep Jain', '+919876500104', 'b2b@apexsupplies.in', 'net30', false, null],
  ].map(([id, name, category, contactPerson, phoneNumber, email, paymentTerms, isPreferred, gstNumber]) => ({
    ...base(id), name, category, contactPerson, phoneNumber, email, paymentTerms, isPreferred, gstNumber,
  }));

  const inventory = [
    ['seed_inv01', 'Chicken Breast', 'food', 28, 10, 'kg', 290, 'seed_v1'],
    ['seed_inv02', 'Paneer', 'food', 6, 12, 'kg', 340, 'seed_v2'], // LOW
    ['seed_inv03', 'Basmati Rice', 'food', 65, 20, 'kg', 115, 'seed_v1'],
    ['seed_inv04', 'Cooking Oil', 'food', 38, 15, 'liters', 155, 'seed_v1'],
    ['seed_inv05', 'Fresh Cream', 'food', 4, 10, 'liters', 240, 'seed_v2'], // LOW
    ['seed_inv06', 'Butter', 'food', 14, 6, 'kg', 520, 'seed_v2'],
    ['seed_inv07', 'Tomatoes', 'food', 22, 10, 'kg', 45, 'seed_v1'],
    ['seed_inv08', 'Onions', 'food', 35, 15, 'kg', 38, 'seed_v1'],
    ['seed_inv09', 'Kingfisher Ultra Cases', 'beverage', 48, 24, 'bottles', 110, 'seed_v3'],
    ['seed_inv10', 'Tonic Water', 'beverage', 10, 24, 'bottles', 55, 'seed_v3'], // LOW
    ['seed_inv11', 'Sula Shiraz Bottles', 'beverage', 18, 8, 'bottles', 780, 'seed_v3'],
    ['seed_inv12', 'Espresso Beans', 'beverage', 8, 3, 'kg', 950, 'seed_v3'],
    ['seed_inv13', 'Bath Towels', 'housekeeping', 96, 30, 'pieces', 180, 'seed_v4'],
    ['seed_inv14', 'Guest Amenity Kits', 'housekeeping', 14, 40, 'packs', 95, 'seed_v4'], // LOW
    ['seed_inv15', 'Surface Disinfectant', 'housekeeping', 25, 10, 'liters', 140, 'seed_v4'],
    ['seed_inv16', 'LED Bulbs 9W', 'maintenance', 40, 15, 'pieces', 110, 'seed_v4'],
  ].map(([id, name, category, quantity, minQuantity, unit, pricePerUnit, vendorId]) => ({
    ...base(id), name, category, quantity, minQuantity, unit, pricePerUnit, vendorId, lastRestockedAt: daysAgo(3),
  }));

  const purchaseOrders = [
    {
      ...base('seed_po_1'), poNumber: 'PO-2026-001', vendorId: 'seed_v2', vendorName: 'Capital Dairy Co.',
      status: 'pendingApproval', expectedDeliveryDate: daysAhead(2), notes: 'Urgent paneer & fresh cream restock', taxAmount: 324,
      lineItems: [
        { id: 'l1', inventoryItemId: 'seed_inv02', itemName: 'Paneer', unit: 'kg', orderedQuantity: 15, receivedQuantity: 0, pricePerUnit: 340, isCancelled: false },
        { id: 'l2', inventoryItemId: 'seed_inv05', itemName: 'Fresh Cream', unit: 'liters', orderedQuantity: 12, receivedQuantity: 0, pricePerUnit: 240, isCancelled: false },
      ],
    },
    {
      ...base('seed_po_2'), poNumber: 'PO-2026-002', vendorId: 'seed_v3', vendorName: 'Metro Beverages',
      status: 'sent', expectedDeliveryDate: daysAhead(3), shippingCost: 250, taxAmount: 475,
      lineItems: [
        { id: 'l1', inventoryItemId: 'seed_inv10', itemName: 'Tonic Water', unit: 'bottles', orderedQuantity: 48, receivedQuantity: 0, pricePerUnit: 55, isCancelled: false },
      ],
    },
    {
      ...base('seed_po_3'), poNumber: 'PO-2026-003', vendorId: 'seed_v1', vendorName: 'Fresh Farms Produce',
      status: 'completed', expectedDeliveryDate: daysAgo(4),
      lineItems: [
        { id: 'l1', inventoryItemId: 'seed_inv01', itemName: 'Chicken Breast', unit: 'kg', orderedQuantity: 25, receivedQuantity: 25, pricePerUnit: 290, isCancelled: false },
        { id: 'l2', inventoryItemId: 'seed_inv03', itemName: 'Basmati Rice', unit: 'kg', orderedQuantity: 50, receivedQuantity: 50, pricePerUnit: 115, isCancelled: false },
      ],
    },
  ];

  const goodsReceipts = [
    {
      ...base('seed_grn_1'), grnNumber: 'GRN-2026-001', purchaseOrderId: 'seed_po_3', purchaseOrderNumber: 'PO-2026-003',
      vendorId: 'seed_v1', vendorName: 'Fresh Farms Produce', receivedAt: daysAgo(4), receivedBy: 'seed_user_manager',
      receivedByName: 'Ananya Verma', deliveryPersonName: 'Mohan Lal', deliveryPersonPhone: '+919876500999', invoiceNumber: 'FF-INV-8821',
      lineItems: [
        { id: 'g1', inventoryItemId: 'seed_inv01', itemName: 'Chicken Breast', unit: 'kg', quantityReceived: 25, pricePerUnit: 290, qualityCheckPassed: true },
        { id: 'g2', inventoryItemId: 'seed_inv03', itemName: 'Basmati Rice', unit: 'kg', quantityReceived: 50, pricePerUnit: 115, qualityCheckPassed: true },
      ],
    },
    {
      ...base('seed_grn_2'), grnNumber: 'GRN-2026-002', vendorId: 'seed_v4', vendorName: 'Apex Hospitality Supplies',
      receivedAt: daysAgo(8), receivedBy: 'seed_user_housekeeping_1', receivedByName: 'Sunita Devi',
      invoiceNumber: 'APX-4410', notes: 'Direct purchase of housekeeping stock',
      lineItems: [
        { id: 'g1', inventoryItemId: 'seed_inv13', itemName: 'Bath Towels', unit: 'pieces', quantityReceived: 40, pricePerUnit: 180, qualityCheckPassed: true },
      ],
    },
  ];

  const loyaltyTiers = [
    { ...base('seed_tier_bronze'), name: 'Bronze', minSpend: 0, earnMultiplier: 1.0, redeemMultiplier: 1.0, benefits: ['5% birthday discount'], isActive: true },
    { ...base('seed_tier_silver'), name: 'Silver', minSpend: 15000, earnMultiplier: 1.5, redeemMultiplier: 1.0, benefits: ['Free dessert', 'Priority seating'], isActive: true },
    { ...base('seed_tier_gold'), name: 'Gold', minSpend: 50000, earnMultiplier: 2.0, redeemMultiplier: 1.25, benefits: ['Room upgrade', 'Complimentary breakfast', 'Late checkout'], isActive: true },
  ];

  const pointRules = [
    { ...base('seed_pr_bill'), earnType: 'billAmount', earnValue: 1, applicableCategoryIds: [], applicableItemIds: [], minBillAmount: 500, isActive: true },
    { ...base('seed_pr_alcohol'), earnType: 'category', earnValue: 2, applicableCategoryIds: ['alcohol'], applicableItemIds: [], minBillAmount: 1000, isActive: true },
  ];

  const customers = [
    ['seed_c1', 'Amit Patel', '+919988776601', 'amit.patel@example.com', 6, 58400, 'seed_tier_gold', 2450, 1850],
    ['seed_c2', 'Sneha Reddy', '+919988776602', 'sneha.reddy@example.com', 4, 24600, 'seed_tier_silver', 980, 780],
    ['seed_c3', 'Rohan Kulkarni', '+919988776603', 'rohan.k@example.com', 3, 19200, 'seed_tier_silver', 640, 640],
    ['seed_c4', 'Kavita Deshmukh', '+919988776604', 'kavita.d@example.com', 8, 74500, 'seed_tier_gold', 3200, 2400],
    ['seed_c5', 'Siddharth Rao', '+919988776605', 'sid.rao@example.com', 1, 3400, 'seed_tier_bronze', 120, 120],
    ['seed_c6', 'Nandini Iyer', '+919988776606', 'nandini.i@example.com', 2, 8900, 'seed_tier_bronze', 290, 290],
    ['seed_c7', 'Harsh Vardhan', '+919988776607', 'harsh.v@example.com', 3, 17500, 'seed_tier_silver', 520, 420],
    ['seed_c8', 'Divya Menon', '+919988776608', 'divya.m@example.com', 1, 2150, 'seed_tier_bronze', 75, 75],
  ].map(([id, name, phone, email, totalBookings, totalSpent, tierId, totalPoints, availablePoints]) => ({
    ...base(id), name, phone, email, totalBookings, totalSpent, lastVisit: daysAgo(2),
    loyaltyInfo: { tierId, totalPoints, availablePoints, lifetimeSpend: totalSpent, lastActivityAt: daysAgo(2) },
  }));

  const offers = [
    { ...base('seed_offer_welcome'), name: 'Welcome 10% Off', offerType: 'bill', discountType: 'percent', discountValue: 10, minBillAmount: 500, maxDiscountAmount: 250, usageLimitPerDay: 0, autoApply: false, isActive: true, description: 'First visit discount', applicableItemIds: [], applicableCategoryIds: [], applicableDays: [] },
    { ...base('seed_offer_starter'), name: 'Flat ₹100 Off Starters', offerType: 'category', discountType: 'flat', discountValue: 100, minBillAmount: 600, maxDiscountAmount: -1, usageLimitPerDay: 0, autoApply: false, isActive: true, description: 'Evening starter combo offer', applicableItemIds: [], applicableCategoryIds: ['starter'], applicableDays: [] },
    { ...base('seed_offer_biryani'), name: 'Biryani Fest 15%', offerType: 'item', discountType: 'percent', discountValue: 15, minBillAmount: 0, maxDiscountAmount: -1, usageLimitPerDay: 0, autoApply: false, isActive: true, description: 'Weekend biryani special', applicableItemIds: ['seed_m10', 'seed_m11'], applicableCategoryIds: [], applicableDays: [] },
    { ...base('seed_offer_promo'), name: 'SARGON200', offerType: 'promo', discountType: 'flat', discountValue: 200, minBillAmount: 1500, maxDiscountAmount: -1, usageLimitPerDay: 50, autoApply: false, isActive: true, description: 'Promo code for repeat guests', applicableItemIds: [], applicableCategoryIds: [], applicableDays: [] },
  ];

  const happyHours = [
    { ...base('seed_hh_evening'), name: 'Evening Happy Hour', applicableDays: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'], startTime: '17:00', endTime: '19:30', applicableCategoryIds: ['alcohol'], applicableItemIds: [], discountType: 'percent', discountValue: 20, autoApply: true, isActive: true, priority: 1 },
    { ...base('seed_hh_afternoon'), name: 'Mocktail & Coffee Break', applicableDays: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'], startTime: '14:00', endTime: '16:30', applicableCategoryIds: ['drink'], applicableItemIds: [], discountType: 'percent', discountValue: 15, autoApply: true, isActive: true, priority: 0 },
  ];

  const bookings = [
    { ...base('seed_bk1'), guestName: 'Amit Patel', guestPhone: '+919988776601', guestEmail: 'amit.patel@example.com', roomId: 'seed_r102', checkIn: daysAgo(1), checkOut: daysAhead(2), totalAmount: 12600, status: 'checkedIn', bookedBy: 'seed_user_frontDesk', customerId: 'seed_c1', numberOfGuests: 2, paidAmount: 5000, paymentMethod: 'upi', _schemaVersion: 2 },
    { ...base('seed_bk2'), guestName: 'Kavita Deshmukh', guestPhone: '+919988776604', guestEmail: 'kavita.d@example.com', roomId: 'seed_r201', checkIn: iso(), checkOut: daysAhead(3), totalAmount: 17400, status: 'checkedIn', bookedBy: 'seed_user_frontDesk', customerId: 'seed_c4', numberOfGuests: 2, paidAmount: 10000, paymentMethod: 'card', _schemaVersion: 2 },
    { ...base('seed_bk3'), guestName: 'Harsh Vardhan', guestPhone: '+919988776607', roomId: 'seed_r202', checkIn: daysAhead(2), checkOut: daysAhead(4), totalAmount: 11600, status: 'confirmed', bookedBy: 'seed_user_frontDesk', customerId: 'seed_c7', numberOfGuests: 2, paidAmount: 2000, paymentMethod: 'upi', _schemaVersion: 2 },
  ];

  const mkItem = (id, mId, qty, course, kdsStatus, firedAt = null) => {
    const m = menuById[mId];
    return { id, menuItemId: m.id, categoryId: m.category, name: m.name, price: m.price, quantity: qty, kdsStatus, firedAt, course, expectedPrepTimeMinutes: m.preparationTimeMinutes, discountAmount: 0, isComplimentary: false };
  };

  const orders = [
    { ...base('seed_ord_active_1'), tableId: 'seed_t1', tableNumber: 'T1', status: 'pending', openedAt: minsAgo(8), paxCount: 3, priority: 'normal', waiterName: 'Karan Mehta', guestName: 'Walk-in Guest', paymentStatus: 'pending', items: [mkItem('oi_a1_1', 'seed_m01', 1, 'starters', 'pending'), mkItem('oi_a1_2', 'seed_m19', 2, 'drinks', 'pending')] },
    { ...base('seed_ord_active_2'), tableId: 'seed_t2', tableNumber: 'T2', status: 'cooking', openedAt: minsAgo(28), paxCount: 4, priority: 'rush', waiterName: 'Karan Mehta', customerId: 'seed_c2', guestName: 'Sneha Reddy', orderNotes: 'Rush order — anniversary dinner', paymentStatus: 'pending', items: [mkItem('oi_a2_1', 'seed_m02', 1, 'starters', 'served', minsAgo(25)), mkItem('oi_a2_2', 'seed_m06', 2, 'mains', 'preparing', minsAgo(18)), mkItem('oi_a2_3', 'seed_m12', 4, 'mains', 'fired', minsAgo(6))] },
    { ...base('seed_ord_active_3'), tableId: 'seed_o3', tableNumber: 'O3', status: 'ready', openedAt: minsAgo(35), paxCount: 5, priority: 'vip', waiterName: 'Deepak Nair', customerId: 'seed_c4', guestName: 'Kavita Deshmukh', paymentStatus: 'pending', items: [mkItem('oi_a3_1', 'seed_m09', 2, 'mains', 'ready', minsAgo(30)), mkItem('oi_a3_2', 'seed_m22', 2, 'drinks', 'served', minsAgo(32))] },
    { ...base('seed_ord_room_1'), tableId: 'room_102', tableNumber: 'R102', roomId: 'seed_r102', bookingId: 'seed_bk1', status: 'cooking', openedAt: minsAgo(15), paxCount: 2, priority: 'normal', waiterName: 'Deepak Nair', customerId: 'seed_c1', guestName: 'Amit Patel', orderNotes: 'Room service — extra cutlery', paymentStatus: 'toRoom', paymentMethod: 'billToRoom', items: [mkItem('oi_r1_1', 'seed_m11', 1, 'mains', 'preparing', minsAgo(12)), mkItem('oi_r1_2', 'seed_m13', 2, 'desserts', 'pending')] },
  ];

  const bills = [];
  const histSpecs = [
    ['seed_ord_h1', 'seed_t3', 'T3', 'seed_c1', 'Amit Patel', 1, 'paid', 'upi', 'seed_m06', 2, 'seed_m12', 4],
    ['seed_ord_h2', 'seed_t4', 'T4', 'seed_c2', 'Sneha Reddy', 2, 'paid', 'card', 'seed_m08', 1, 'seed_m10', 2],
    ['seed_ord_h3', 'seed_o1', 'O1', 'seed_c3', 'Rohan Kulkarni', 4, 'paid', 'cash', 'seed_m01', 2, 'seed_m21', 4],
    ['seed_ord_h4', 'seed_p1', 'P1', 'seed_c4', 'Kavita Deshmukh', 6, 'partiallyPaid', 'card', 'seed_m09', 3, 'seed_m23', 4],
    ['seed_ord_h5', 'seed_b1', 'B1', 'seed_c5', 'Siddharth Rao', 9, 'paid', 'upi', 'seed_m04', 1, 'seed_m24', 2],
    ['seed_ord_h6', 'seed_t5', 'T5', 'seed_c6', 'Nandini Iyer', 12, 'pending', 'cash', 'seed_m07', 2, 'seed_m14', 2],
    ['seed_ord_h7', 'seed_o2', 'O2', 'seed_c7', 'Harsh Vardhan', 16, 'paid', 'upi', 'seed_m11', 2, 'seed_m19', 2],
    ['seed_ord_h8', 'seed_t1', 'T1', 'seed_c8', 'Divya Menon', 21, 'paid', 'card', 'seed_m03', 1, 'seed_m20', 2],
  ];

  for (const [id, tableId, tableNumber, customerId, guestName, dAgo, paymentStatus, paymentMethod, m1, q1, m2, q2] of histSpecs) {
    const ts = daysAgo(dAgo);
    const items = [mkItem(`${id}_1`, m1, q1, 'mains', 'served'), mkItem(`${id}_2`, m2, q2, 'drinks', 'served')];
    orders.push({ ...base(id), tableId, tableNumber, status: 'served', openedAt: ts, createdOn: ts, paxCount: 2, priority: 'normal', waiterName: 'Karan Mehta', customerId, guestName, paymentStatus, paymentMethod, items });
    const subTotal = items.reduce((s, i) => s + i.price * i.quantity, 0);
    const sc = +(subTotal * 0.1).toFixed(2);
    const tax = +(subTotal * 0.025).toFixed(2);
    const grandTotal = +(subTotal + sc + tax * 2).toFixed(2);
    const payments = paymentStatus === 'paid'
      ? [{ id: `pay_${id}`, amount: grandTotal, method: paymentMethod, timestamp: ts }]
      : paymentStatus === 'partiallyPaid'
        ? [{ id: `pay_${id}`, amount: Math.round(grandTotal * 0.5), method: paymentMethod, timestamp: ts }]
        : [];
    bills.push({
      ...base(`seed_bill_${id.replace('seed_ord_', '')}`),
      tableId, orderIds: [id], subTotal, taxRuleId: 'gst_5', serviceChargeRuleId: 'sc_10',
      taxSummary: { subTotal, serviceChargeAmount: sc, taxableAmount: subTotal, cgstAmount: tax, sgstAmount: tax, igstAmount: 0, totalDiscountAmount: 0, totalTax: tax * 2, grandTotal },
      paymentStatus, paymentMethod, openedAt: ts, closedAt: paymentStatus === 'paid' ? ts : null,
      serviceChargeApplied: true, discounts: [], payments, customerId, redeemedPoints: 0, createdOn: ts,
    });
  }

  const folios = [
    { ...base('seed_folio_bk1'), roomId: 'seed_r102', bookingId: 'seed_bk1', billIds: [], totalAmount: 12600, paymentStatus: 'partiallyPaid' },
    { ...base('seed_folio_bk2'), roomId: 'seed_r201', bookingId: 'seed_bk2', billIds: [], totalAmount: 17400, paymentStatus: 'partiallyPaid' },
  ];

  const checklists = [
    { ...base('seed_cl_opening'), title: 'Restaurant Opening Checklist', description: 'Pre-shift kitchen & floor readiness', type: 'general', status: 'completed', assignedRole: 'manager', dueDate: iso(), completedBy: 'seed_user_manager', isTimeBound: true, recurrence: 'daily', items: [{ id: '1', task: 'Verify cash float', isCompleted: true }, { id: '2', task: 'Inspect POS & KDS tablets', isCompleted: true }] },
    { ...base('seed_cl_hk_f1'), title: 'Floor 1 Housekeeping Round', description: 'Daily linen & sanitation check', type: 'housekeeping', status: 'inProgress', assignedRole: 'housekeeping', dueDate: hoursAhead(3), isTimeBound: true, recurrence: 'daily', items: [{ id: '1', task: 'Clean Room 101', isCompleted: true }, { id: '2', task: 'Sanitize Room 103', isCompleted: false }] },
    { ...base('seed_cl_maint_hvac'), title: 'HVAC & Generator Inspection', description: 'Weekly preventive check', type: 'maintenance', status: 'pending', assignedRole: 'maintenance', dueDate: daysAhead(1), isTimeBound: true, recurrence: 'weekly', items: [{ id: '1', task: 'Test DG auto-switch', isCompleted: false }, { id: '2', task: 'Clean lobby AC filters', isCompleted: false }] },
    { ...base('seed_cl_sec_night'), title: 'Night Perimeter Security', description: 'Doors, CCTV & parking verification', type: 'security', status: 'pending', assignedRole: 'security', dueDate: hoursAhead(8), isTimeBound: true, recurrence: 'daily', items: [{ id: '1', task: 'Verify all CCTV cameras online', isCompleted: false }, { id: '2', task: 'Lock banquet back exit', isCompleted: false }] },
    { ...base('seed_cl_table_t5'), title: 'Deep Clean Table T5', description: 'Post-billing turnover reset', type: 'housekeeping', status: 'overdue', assignedRole: 'housekeeping', dueDate: minsAgo(20), isTimeBound: true, recurrence: 'none', items: [{ id: '1', task: 'Sanitize table & chairs', isCompleted: false }, { id: '2', task: 'Restock cutlery & napkins', isCompleted: false }] },
  ];

  const incidents = [
    { ...base('seed_inc_1'), title: 'AC not cooling in Room 203', description: 'Compressor trip reported during inspection', reportedBy: 'seed_user_frontDesk', reportedByName: 'Riya Kapoor', timestamp: hoursAgo(5), priority: 'high', status: 'inProgress', location: 'Room 203', assignedTo: 'seed_user_maintenance', assignedToName: 'Ramesh Yadav' },
    { ...base('seed_inc_2'), title: 'Minor spill near Bar Counter', description: 'Glass broken during rush hour; area cordoned', reportedBy: 'seed_user_waiter_1', reportedByName: 'Karan Mehta', timestamp: hoursAgo(2), priority: 'low', status: 'resolved', location: 'Bar Area', assignedTo: 'seed_user_housekeeping_1', assignedToName: 'Sunita Devi', resolvedAt: hoursAgo(1), resolutionNotes: 'Cleaned and dried safely' },
    { ...base('seed_inc_3'), title: 'Walk-in freezer temp spike', description: 'Temperature rose to -4°C; technician notified', reportedBy: 'seed_user_chef', reportedByName: 'Arjun Malhotra', timestamp: minsAgo(45), priority: 'critical', status: 'open', location: 'Main Kitchen', assignedTo: 'seed_user_maintenance', assignedToName: 'Ramesh Yadav' },
    { ...base('seed_inc_4'), title: 'WiFi drop on Floor 2', description: 'Access point reboot needed near Room 201', reportedBy: 'seed_user_frontDesk', reportedByName: 'Riya Kapoor', timestamp: hoursAgo(1), priority: 'medium', status: 'open', location: 'Floor 2' },
  ];

  const hallFeatures = [
    { ...base('seed_hf_dj'), name: 'DJ & Sound System', description: 'Concert-grade PA, mixer, and lighting', defaultPrice: 18000, isActive: true },
    { ...base('seed_hf_decor'), name: 'Floral Stage Decor', description: 'Custom theme backdrop and table centerpieces', defaultPrice: 25000, isActive: true },
    { ...base('seed_hf_lighting'), name: 'LED Mood Lighting', description: 'DMX uplighting, fairy canopy, and truss wash', defaultPrice: 14000, isActive: true },
    { ...base('seed_hf_av'), name: 'HD Projector & Mics', description: '4K laser projector, lapel & cordless mics, screen', defaultPrice: 12000, isActive: true },
    { ...base('seed_hf_band'), name: 'Live Band Setup', description: 'Stage risers, monitors, and acoustic mixing', defaultPrice: 35000, isActive: true },
    { ...base('seed_hf_photo'), name: 'Photography & Videography', description: 'Candid photo team, drone & 4K highlight reel', defaultPrice: 28000, isActive: true },
    { ...base('seed_hf_jain'), name: 'Jain / Veg Live Counter', description: 'Dedicated pure-veg & Jain chaat/tawa live station', defaultPrice: 22000, isActive: true },
    { ...base('seed_hf_valet'), name: 'Valet Parking & Security', description: 'Uniformed valet team, barricading, and bouncers', defaultPrice: 10000, isActive: true },
  ];

  const halls = [
    { ...base('seed_hall_grand'), name: 'Grand Ballroom', capacity: 500, category: 'Banquet Hall', description: 'Pillarless luxury banquet hall with bridal suite & grand stage', includedEquipment: ['DJ & Sound System', 'Floral Stage Decor', 'LED Mood Lighting', 'Stage Risers', 'Valet Parking & Security', 'AC & Power Backup'], featureIds: ['seed_hf_dj', 'seed_hf_decor', 'seed_hf_lighting', 'seed_hf_band', 'seed_hf_photo', 'seed_hf_jain', 'seed_hf_valet'], isActive: true },
    { ...base('seed_hall_jade'), name: 'Jade Banquet Hall', capacity: 250, category: 'Party Hall', description: 'Elegant chandelier banquet ideal for sangeet & receptions', includedEquipment: ['DJ & Sound System', 'Party Decor', 'LED Mood Lighting', 'Jain / Veg Live Counter'], featureIds: ['seed_hf_dj', 'seed_hf_decor', 'seed_hf_lighting', 'seed_hf_jain'], isActive: true },
    { ...base('seed_hall_emerald'), name: 'Emerald Conference Room', capacity: 120, category: 'Conference Hall', description: 'Acoustic corporate hall with dual screens & break-out foyer', includedEquipment: ['HD Projector & Mics', 'Dual Projection Screens', 'AC & Power Backup', 'High-Speed WiFi'], featureIds: ['seed_hf_av', 'seed_hf_lighting', 'seed_hf_valet'], isActive: true },
    { ...base('seed_hall_rooftop'), name: 'Rooftop Terrace Lawn', capacity: 300, category: 'Rooftop / Lawn', description: 'Open-air manicured lawn overlooking the Connaught Place skyline', includedEquipment: ['LED Mood Lighting', 'Live Band Setup', 'Photography & Videography', 'Valet Parking & Security'], featureIds: ['seed_hf_dj', 'seed_hf_lighting', 'seed_hf_band', 'seed_hf_photo', 'seed_hf_valet'], isActive: true },
    { ...base('seed_hall_ruby'), name: 'Ruby Kitty Lounge', capacity: 60, category: 'Kitty Lounge', description: 'Intimate velvet lounge for kitty parties, showers & birthdays', includedEquipment: ['DJ & Sound System', 'Floral Stage Decor', 'Jain / Veg Live Counter'], featureIds: ['seed_hf_dj', 'seed_hf_decor', 'seed_hf_jain'], isActive: true },
    { ...base('seed_hall_board'), name: 'Executive Boardroom', capacity: 24, category: 'Executive Boardroom', description: 'Mahogany boardroom with video conferencing & pantry service', includedEquipment: ['HD Projector & Mics', 'Video Conferencing System', 'AC & Power Backup'], featureIds: ['seed_hf_av'], isActive: true },
  ];

  const eventTaxes = [
    { ...base('seed_etax_18'), name: 'Event GST 18%', cgstPercent: 9.0, sgstPercent: 9.0, igstPercent: 0, isActive: true },
  ];

  const events = [
    { ...base('seed_evt_1'), name: 'Sharma Wedding & Sangeet', guestName: 'Rahul Sharma', guestPhone: '+919900112233', date: daysAhead(12), startTime: '18:00', endTime: '23:30', hallIds: ['seed_hall_grand'], menuItemIds: ['seed_m01', 'seed_m06', 'seed_m07', 'seed_m13', 'seed_m25'], expectedPax: 380, status: 'confirmed', pricing: { category: 'perPax', basePrice: 0, perPaxRate: 1650, addOns: [], taxRuleId: 'seed_etax_18' }, advancePayment: 250000, eventType: 'Wedding / Sangeet', foodSource: 'inHouse', foodNotes: 'Separate pure Jain counter; 4 live chaat stations', seatingLayout: 'Round Tables + Dance Floor', customAddOns: ['Bride & Groom Entry Cold Pyro', 'Dhol Players (2)'], featureSelections: [{ featureId: 'seed_hf_dj', isSelected: true, arrangement: 'management' }, { featureId: 'seed_hf_decor', isSelected: true, arrangement: 'management' }, { featureId: 'seed_hf_jain', isSelected: true, arrangement: 'management' }] },
    { ...base('seed_evt_2'), name: 'FinTech Q4 Corporate Conference', guestName: 'Meera Krishnan', guestPhone: '+919900112244', date: daysAhead(5), startTime: '09:30', endTime: '17:30', hallIds: ['seed_hall_emerald'], menuItemIds: ['seed_m03', 'seed_m18', 'seed_m20', 'seed_m28'], expectedPax: 95, status: 'confirmed', pricing: { category: 'package', basePrice: 145000, perPaxRate: 0, addOns: [], taxRuleId: 'seed_etax_18' }, advancePayment: 50000, eventType: 'Corporate Conference', foodSource: 'mixed', foodNotes: 'In-house tea/lunch buffet; boxed evening snacks from client bakery', seatingLayout: 'Theatre Style', customAddOns: ['Registration Desk & Lanyards', 'High-Speed WiFi Voucher'], featureSelections: [{ featureId: 'seed_hf_av', isSelected: true, arrangement: 'management' }, { featureId: 'seed_hf_valet', isSelected: true, arrangement: 'management' }] },
    { ...base('seed_evt_3'), name: 'South Delhi Ladies Kitty Party', guestName: 'Poonam Bhatia', guestPhone: '+919900112255', date: daysAhead(2), startTime: '13:00', endTime: '17:00', hallIds: ['seed_hall_ruby'], menuItemIds: ['seed_m25', 'seed_m27', 'seed_m14', 'seed_m33', 'seed_m34'], expectedPax: 42, status: 'live', pricing: { category: 'perPax', basePrice: 0, perPaxRate: 950, addOns: [], taxRuleId: 'seed_etax_18' }, advancePayment: 20000, eventType: 'Ladies Kitty Party', foodSource: 'inHouse', foodNotes: '100% vegetarian high-tea menu with no onion-garlic option', seatingLayout: 'Cluster / Lounge Seating', customAddOns: ['Tambola & Anchor Host', 'Floral Photo Booth'], featureSelections: [{ featureId: 'seed_hf_decor', isSelected: true, arrangement: 'management' }] },
    { ...base('seed_evt_4'), name: "Aarav's 50th Birthday Celebration", guestName: 'Rajiv Malhotra', guestPhone: '+919900112266', date: daysAhead(18), startTime: '19:30', endTime: '23:30', hallIds: ['seed_hall_rooftop'], menuItemIds: [], expectedPax: 140, status: 'draft', pricing: { category: 'package', basePrice: 120000, perPaxRate: 0, addOns: [], taxRuleId: 'seed_etax_18' }, advancePayment: 30000, eventType: 'Birthday Celebration', foodSource: 'outside', foodNotes: 'Client bringing certified outside caterer; hotel provides crockery & service staff', seatingLayout: 'Cocktail High-Tops + Buffet Line', customAddOns: ['Custom Cake Table Setup', 'Acoustic Saxophonist'], featureSelections: [{ featureId: 'seed_hf_dj', isSelected: true, arrangement: 'customer' }, { featureId: 'seed_hf_lighting', isSelected: true, arrangement: 'management' }] },
    { ...base('seed_evt_5'), name: 'Kapoor-Mehta Engagement Ceremony', guestName: 'Sanjay Kapoor', guestPhone: '+919900112277', date: daysAgo(6), startTime: '19:00', endTime: '23:00', hallIds: ['seed_hall_jade'], menuItemIds: [], expectedPax: 210, status: 'closed', pricing: { category: 'package', basePrice: 210000, perPaxRate: 0, addOns: [], taxRuleId: 'seed_etax_18' }, advancePayment: 210000, eventType: 'Engagement Ceremony', foodSource: 'none', foodNotes: 'Venue-only booking; no catering required', seatingLayout: 'U-Shape Stage View', customAddOns: ['Ring Ceremony Pedestal', 'Red Carpet Entrance'], featureSelections: [{ featureId: 'seed_hf_photo', isSelected: true, arrangement: 'management' }, { featureId: 'seed_hf_decor', isSelected: true, arrangement: 'management' }] },
  ];

  const eventPos = [
    { ...base('seed_epo_1'), eventId: 'seed_evt_1', vendorId: 'seed_v4', description: 'Floral mandap & lighting rental', cost: 42000, isPaid: false, isPassedToCustomer: true },
  ];

  const eventStaff = [
    { ...base('seed_estaff_1'), eventId: 'seed_evt_1', managerId: 'seed_user_manager', staffIds: ['seed_user_waiter_1', 'seed_user_waiter_2', 'seed_user_security'] },
  ];

  const eventIncidents = [
    { ...base('seed_einc_1'), eventId: 'seed_evt_5', title: 'Broken crystal wine glasses (6)', description: 'Accidental damage during toast', timestamp: daysAgo(6), reportedBy: 'seed_user_waiter_1', financialImpact: 3600, isResolved: true },
  ];

  const auditLogs = [
    { id: 'seed_audit_1', actionType: 'create', performedBy: 'seed_user_waiter_1', performedByRole: 'waiter', userName: 'Karan Mehta', entity: 'order', hotelId, timestamp: minsAgo(28), description: 'Fired rush order KOT for Table T2 (Sneha Reddy)', isSeed: true },
    { id: 'seed_audit_2', actionType: 'createPO', performedBy: 'seed_user_manager', performedByRole: 'manager', userName: 'Ananya Verma', entity: 'inventory', hotelId, timestamp: hoursAgo(6), description: 'Created PO-2026-001 (Paneer & Fresh Cream) pending owner approval', isSeed: true },
    { id: 'seed_audit_3', actionType: 'statusChange', performedBy: 'seed_user_maintenance', performedByRole: 'maintenance', userName: 'Ramesh Yadav', entity: 'room', hotelId, timestamp: hoursAgo(5), description: 'Marked Room 203 as Maintenance due to AC compressor trip', isSeed: true },
    { id: 'seed_audit_4', actionType: 'checkIn', performedBy: 'seed_user_frontDesk', performedByRole: 'frontDesk', userName: 'Riya Kapoor', entity: 'booking', hotelId, timestamp: hoursAgo(3), description: 'Checked in Kavita Deshmukh to Deluxe Room 201', isSeed: true },
    { id: 'seed_audit_5', actionType: 'complete', performedBy: 'seed_user_manager', performedByRole: 'manager', userName: 'Ananya Verma', entity: 'checklists', hotelId, timestamp: hoursAgo(8), description: 'Completed Restaurant Opening Checklist for morning shift', isSeed: true },
    { id: 'seed_audit_6', actionType: 'roleChange', performedBy: 'seed_user_owner', performedByRole: 'owner', targetUserId: 'seed_user_waiter_2', userName: 'Vikram Singhania', entity: 'user', hotelId, timestamp: daysAgo(1), description: 'Updated shift assignment for Deepak Nair to Garden Deck', isSeed: true },
    { id: 'seed_audit_7', actionType: 'approve', performedBy: 'seed_user_owner', performedByRole: 'owner', userName: 'Vikram Singhania', entity: 'events', hotelId, timestamp: hoursAgo(10), description: 'Confirmed Sharma Wedding & Sangeet (380 pax, Grand Ballroom)', isSeed: true },
    { id: 'seed_audit_8', actionType: 'update', performedBy: 'seed_user_manager', performedByRole: 'manager', userName: 'Ananya Verma', entity: 'hall', hotelId, timestamp: daysAgo(2), description: 'Updated capacity & lighting package for Rooftop Terrace Lawn', isSeed: true },
  ];

  return {
    hotelDoc,
    rootCollections: { users, audit_logs: auditLogs },
    tenantCollections: {
      settings, taxRules, serviceChargeRules, tables, rooms, menu_items: menuItems,
      vendors, inventory, purchaseOrders, goodsReceipts, loyalty_tiers: loyaltyTiers,
      point_rules: pointRules, customers, offers, happy_hours: happyHours, bookings,
      orders, bills, folios, checklists, incidents, hall_features: hallFeatures,
      halls, event_taxes: eventTaxes, events, event_pos: eventPos,
      event_staff: eventStaff, event_incidents: eventIncidents,
    },
  };
}

async function main() {
  const data = buildDataset();
  const rootCount = Object.values(data.rootCollections).reduce((s, a) => s + a.length, 0);
  const tenantCount = Object.values(data.tenantCollections).reduce((s, a) => s + a.length, 0);
  const total = 1 + rootCount + tenantCount;

  if (isDryRun) {
    console.log(`[DRY RUN] Would upsert ${total} seed documents for hotel "${hotelId}":`);
    console.log(`  hotels/${hotelId}: 1`);
    for (const [k, docs] of Object.entries(data.rootCollections)) console.log(`  ${k}: ${docs.length}`);
    for (const [k, docs] of Object.entries(data.tenantCollections)) console.log(`  hotels/${hotelId}/${k}: ${docs.length}`);
    return;
  }

  const admin = require('firebase-admin');
  if (!admin.apps.length) admin.initializeApp();
  const db = admin.firestore();

  const writes = [{ ref: db.collection('hotels').doc(hotelId), payload: data.hotelDoc }];
  for (const [col, docs] of Object.entries(data.rootCollections)) {
    for (const doc of docs) writes.push({ ref: db.collection(col).doc(doc.id), payload: doc });
  }
  const hotelRef = db.collection('hotels').doc(hotelId);
  for (const [col, docs] of Object.entries(data.tenantCollections)) {
    for (const doc of docs) writes.push({ ref: hotelRef.collection(col).doc(doc.id), payload: doc });
  }

  // Firestore batch limit is 500 writes.
  for (let i = 0; i < writes.length; i += 400) {
    const batch = db.batch();
    for (const w of writes.slice(i, i + 400)) batch.set(w.ref, w.payload, { merge: true });
    await batch.commit();
  }
  console.log(`Seeded ${writes.length} documents for hotel "${hotelId}" (merge: true, isSeed: true).`);
}

main().catch((err) => {
  console.error('Seed failed:', err);
  process.exit(1);
});
