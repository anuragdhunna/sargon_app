# Sargon App — Firestore Seeding & Go-Live Cleanup

Deterministic, idempotent showcase data seeding for **Cloud Firestore** (`sargon-25f65`).
Every seeded document uses a predictable ID (mostly `seed_*`), `merge: true`, and `isSeed: true` so it can be re-run safely and wiped cleanly before go-live.

## Prerequisites
- Node.js 18+
- `firebase-admin` installed in your environment (`npm install firebase-admin` or run from a directory that has it, e.g. `NODE_PATH=./functions/node_modules`)
- Credentials pointing to the target Firebase project:
  ```bash
  export GOOGLE_APPLICATION_CREDENTIALS="/path/to/serviceAccountKey.json"
  ```

## 1. Seed Showcase Data (Admin SDK)
Preview what will be written (no writes performed):
```bash
node scripts/seed_firestore.js --hotel=persona_hotel --dry-run
```
Apply the seed (safe to re-run):
```bash
node scripts/seed_firestore.js --hotel=persona_hotel
```

## 2. Verify Seeded Coverage
After seeding, confirm the showcase tenant (`hotels/persona_hotel`) has:
- **Tenant & Config**: `hotels/persona_hotel`, `settings/config`, `taxRules` (`gst_5`, `gst_12`, `gst_18`), `serviceChargeRules` (`sc_10`)
- **Staff Users** (root `users` with both `hotelId` and `hotelIds: [hotelId]`): `owner`, `manager`, `frontDesk`, `chef`, `waiter` (x2), `housekeeping` (x2), `maintenance`, `security`, `staff`
- **Floor & Rooms**: 12 `tables` (Indoor/Outdoor/Bar/Private, mixed statuses, joinable), 8 `rooms` across floors 1–3
- **Restaurant & Procurement**: 24 `menu_items` (all 5 categories), 16 `inventory` items (4 low-stock), 4 `vendors`, 3 `purchaseOrders`, 2 `goodsReceipts`
- **CRM & Offers**: 8 `customers` (Bronze/Silver/Gold), 3 `loyalty_tiers`, 2 `point_rules`, 4 `offers`, 2 `happy_hours`
- **Orders, Bills & Folios**: 4 active `orders` (pending, rush cooking with mixed KDS statuses, VIP ready, room-service linked to `seed_bk1`), 8 historical `served` orders + matching `bills`, 3 `bookings`, 2 `folios`
- **Operations & Events**: 5 `checklists`, 4 `incidents` (low–critical), 3 `halls`, 3 `hall_features`, 3 `events`, `event_taxes`, `event_pos`, `event_staff`, `event_incidents`
- **Audit Logs**: 3 entries in **root** `audit_logs` with `hotelId`

## 3. Clean Up Before Go-Live
Always run dry-run first (this is the default):
```bash
node scripts/cleanup_seed.js --hotel=persona_hotel
```
Execute permanent deletion of **only** `isSeed == true` docs for that hotel:
```bash
node scripts/cleanup_seed.js --hotel=persona_hotel --execute
```
Real production records created by users do **not** have `isSeed: true` and are never touched.
Also remove any demo Firebase Auth users (`*@sargon.com`) from Firebase Console if they were created for testing.
