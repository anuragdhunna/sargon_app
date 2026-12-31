# Sargon App — Firestore Database Schema Map

> **Single Source of Truth** for Cloud Firestore collections, domain models, ownership, foreign keys, security rule scope, and schema drift.  
> **Active Database:** Cloud Firestore (`firestore.rules`). `database.rules.json` is legacy unused Realtime Database (RTDB) rules (locked `false`).  
> **Audit Triggers:** `functions/src/index.ts:59-67` inject `createdBy/On`, `updatedBy/On`, `deletedBy/On`, and `isDeleted` on `hotels/{hotelId}/{collection}/{docId}` (excluding `audit_logs`).

---

## 1. Collection Ownership Table

### Root Collections

| Collection Path | Model (`lib/core/models/`) | Owner Repo / Service | Key FK Links | Rule Scope (`firestore.rules`) |
| :--- | :--- | :--- | :--- | :--- |
| `hotels/{hotelId}` | `Hotel` (`hotel_model.dart`) | `DatabaseHotels` (`database_hotels.dart`), `OwnerRegistrationCubit` | — (tenant root) | Read: `belongsToHotel`; Write: `isSuperAdmin` (`:124-126`) |
| `users/{userId}` | `User` (`user_model.dart`) | `DatabaseUsers`, `DatabaseOwners`, `AuthService`, `EventRepository.streamStaff` | `hotelId`, `hotelIds[]` | Read: self / same-hotel / superAdmin; Create/Update: guarded anti-elevation; Delete: superAdmin (`:71-116`) |
| `audit_logs/{logId}` | `AuditLog` (`audit_log.dart`) | `DatabaseAudit` (`database_audit.dart:4`), `DatabaseSeed` (`:863`) | `hotelId`, `targetUserId`, `performedBy` | Read: admin/manager in hotel or superAdmin; Create: signed-in in hotel; Update/Delete: `false` (`:352-359`) |
| `_migrations/{docId}` | *(untyped metadata)* | `MigrationService` (`migration_service.dart:33`) | — | Read/Write: `isAdminOrManager` (`:119-121`) |

### Tenant Subcollections (`hotels/{hotelId}/...`)

| Subcollection Path | Model (`lib/core/models/`) | Owner Repo / Service | Key FK Links | Rule Scope (`firestore.rules`) |
| :--- | :--- | :--- | :--- | :--- |
| `settings/{docId}` | `AppSettings` (`app_settings_model.dart`) | `DatabaseSettings` | `hotelId` | R: hotel; W: owner/superAdmin (`:129-132`) |
| `taxRules/{docId}` | `TaxRule` (`billing_models.dart`) | `DatabaseBilling`, `EventRepository` (fallback) | `hotelId` | R: hotel; W: owner/superAdmin (`:133-136`) |
| `serviceChargeRules/{docId}` | `ServiceChargeRule` (`billing_models.dart`) | `DatabaseBilling` | `hotelId` | R: hotel; W: owner/superAdmin (`:137-140`) |
| `event_taxes/{docId}` | `TaxRule` (`billing_models.dart`) | `DatabaseEvents`, `EventRepository` | `hotelId` | R: hotel; W: owner/superAdmin (`:141-144`) |
| `event_tax_rules/{docId}` | *(none — phantom rule)* | *(unused in code)* | — | R: hotel; W: owner/superAdmin (`:145-148`) |
| `bills/{docId}` | `Bill` (`billing_models.dart`) | `DatabaseBilling` | `tableId`, `roomId`, `bookingId`, `orderIds[]`, `taxRuleId`, `serviceChargeRuleId`, `customerId` | R: hotel; C/U: staff+; D: owner/superAdmin (`:151-155`) |
| `folios/{docId}` | `RoomFolio` (`billing_models.dart`) | `DatabaseBilling` | `roomId`, `bookingId`, `billIds[]` | R: hotel; C/U: staff+; D: owner/superAdmin (`:156-160`) |
| `payments/{docId}` | *(none — phantom rule)* | *(unused; payments embedded in `Bill.payments[]`)* | — | R: hotel; C/U: staff+; D: owner/superAdmin (`:161-165`) |
| `event_bills/{docId}` | *(none — phantom rule)* | *(unused in code)* | — | R: hotel; C/U: frontDesk+; D: owner/superAdmin (`:166-170`) |
| `event_pos/{docId}` | `EventPO` (`event_models.dart`) | `DatabaseEvents`, `EventRepository` | `eventId`, `vendorId` | R: hotel; C/U: admin/manager; D: owner/superAdmin (`:171-175`) |
| `events/{docId}` | `PrivateEvent` (`event_models.dart`) | `DatabaseEvents`, `EventRepository` | `hallIds[]`, `menuItemIds[]`, `pricing.taxRuleId` | R: hotel; C/U: frontDesk+; D: admin/manager (`:178-182`) |
| `halls/{docId}` | `Hall` (`event_models.dart`) | `DatabaseEvents`, `EventRepository` | `featureIds[]` | R: hotel; C/U/D: admin/manager (`:183-186`) |
| `hall_features/{docId}` | `HallFeature` (`event_models.dart`) | `DatabaseEvents`, `EventRepository` | `hotelId` | R: hotel; C/U/D: admin/manager (`:187-190`) |
| `event_staff/{docId}` | `EventStaffAssignment` (`event_models.dart`) | `DatabaseEvents`, `EventRepository` | `eventId`, `managerId`, `staffIds[]` | R: hotel; C/U/D: admin/manager (`:191-194`) |
| `event_incidents/{docId}` | `EventIncident` (`event_models.dart`) | `DatabaseEvents`, `EventRepository` | `eventId` | R/C/U: hotel; D: admin/manager (`:195-198`) |
| `attendance/{docId}` | `AttendanceRecord` (`hr_models.dart`) | `AttendanceRepository` (`attendance_repository.dart:104`) | `userId`, `hotelId` | R/C/U: self or admin/manager; D: admin/manager (`:201-211`) |
| `customers/{docId}` | `Customer` (`crm_models.dart`) | `DatabaseCustomers`, `ReservationCubit`, `EventCubit` | `hotelId` | R: hotel; C/U: staff+; D: admin/manager (`:214-218`) |
| `offers/{docId}` | `Offer` (`restaurant_models.dart` / `promotion_models.dart`) | `DatabaseOffers` | `applicableCategoryIds[]`, `applicableItemIds[]` | R: hotel; C/U/D: admin/manager (`:219-222`) |
| `happy_hours/{docId}` | `HappyHour` (`promotion_models.dart`) | `DatabaseOffers` | `hotelId` | R: hotel; C/U/D: admin/manager (`:223-226`) |
| `loyalty_tiers/{docId}` | `LoyaltyTier` (`crm_models.dart`) | `DatabaseLoyalty` | `hotelId` | R: hotel; C/U/D: admin/manager (`:227-230`) |
| `point_rules/{docId}` | `PointRule` (`crm_models.dart`) | `DatabaseLoyalty` | `hotelId` | R: hotel; C/U/D: admin/manager (`:231-234`) |
| `point_redemptions/{docId}` | `PointRedemption` (`crm_models.dart`) | `DatabaseLoyalty` *(write-only)* | `hotelId` | R: hotel; C: staff+; U: admin/manager; D: owner/superAdmin (`:235-240`) |
| `inventory/{docId}` | `InventoryItem` (`inventory_models.dart`) | `DatabaseInventory` | `hotelId` | R: hotel; C/D: admin/manager; U: admin/manager or chef/waiter/frontDesk (`quantity` only) (`:243-251`) |
| `vendors/{docId}` | `Vendor` (`inventory_models.dart`) | `DatabaseInventory`, `EventRepository` | `hotelId` | R: hotel; C/U/D: admin/manager (`:252-255`) |
| `purchaseOrders/{docId}` | `PurchaseOrder` (`purchase_models.dart`) | `DatabaseInventory` | `vendorId`, `lineItems[].inventoryItemId` | R: hotel; C/D: admin/manager; U: admin/manager or chef (`status`,`lineItems`) (`:256-264`) |
| `goodsReceipts/{docId}` | `GoodsReceiptNote` (`purchase_models.dart`) | `DatabaseInventory` | `purchaseOrderId`, `vendorId`, `lineItems[].inventoryItemId` | R: hotel; C/U: chef/admin/manager; D: admin/manager (`:265-269`) |
| `menu_items/{docId}` | `MenuItem` (`restaurant_models.dart`) | `DatabaseMenu`, `EventRepository` | `hotelId` | R: hotel; C/U/D: admin/manager (`:272-275`) |
| `rooms/{docId}` | `Room` (`room_model.dart`) | `DatabaseRooms` | `hotelId` | R: hotel; C/D: admin/manager; U: frontDesk+ or housekeeping (`status`) (`:276-284`) |
| `bookings/{docId}` | `Booking` (`booking_model.dart`) | `DatabaseRooms` | `roomId`, `customerId` | R: hotel; C/U: frontDesk+; D: admin/manager (`:285-289`) |
| `tables/{docId}` | `TableEntity` (`restaurant_models.dart`) | `DatabaseTables`, `ReservationCubit` | `joinableTableIds[]`, `currentGroupId` | R: hotel; C/D: admin/manager; U: staff/housekeeping (`:290-294`) |
| `orders/{docId}` | `Order` (`ordering_models.dart`) | `DatabaseOrders` | `tableId`, `roomId`, `bookingId`, `customerId`, `appliedOfferId`, `items[].menuItemId` | R: hotel; C/U: staff/chef/waiter/frontDesk+; D: admin/manager (`:295-299`) |
| `checklists/{docId}` | `Checklist` (`operations_models.dart`) | `DatabaseChecklists` | `hotelId` | R/C/U: hotel; D: admin/manager (`:300-303`) |
| `incidents/{docId}` | `Incident` (`operations_models.dart`) | `DatabaseIncidents` | `hotelId` | R/C/U: hotel; D: admin/manager (`:304-307`) |
| `notifications/{docId}` | `Notification` (`notification_model.dart`) | `NotificationService` (`notification_service.dart:15`) | `hotelId` | R/C/U: hotel; D: admin/manager (`:308-311`) |
| `reservations/{docId}` | `Reservation` (`reservation_model.dart`) | `ReservationCubit` (`reservation_cubit.dart:109`) | `tableId` | R/C/U: waiter/frontDesk+; D: admin/manager (`:314-317`) |
| `waitlist/{docId}` | `WaitlistEntry` (`reservation_model.dart`) | `ReservationCubit` (`reservation_cubit.dart:112`) | `hotelId` | R/C/U: waiter/frontDesk+; D: admin/manager (`:318-321`) |
| `cash_shifts/{docId}` | `CashShift` (`shift_feedback_models.dart`) | `ShiftClosingScreen` (`shift_closing_screen.dart:203,256,331`) | `openedBy`, `closedBy` | R/C/U: waiter/frontDesk+; D: admin/manager (`:324-327`) |
| `feedback/{docId}` | `GuestFeedback` (`shift_feedback_models.dart`) | `FeedbackScreen` (`feedback_screen.dart:249,468,489`) | `hotelId` | C: public (`rating` 1..5, matching `hotelId`); R/U: admin/manager; D: owner/superAdmin (`:330-336`) |
| `audit_logs/{docId}` | *(unused in client code)* | *(none — client writes to root `audit_logs`)* | `hotelId` | R: admin/manager; C: hotel; U/D: `false` (`:339-343`) |

---

## 2. Entity-Relationship Diagram

```mermaid
erDiagram
    Hotel ||--o{ User : "hotelId / hotelIds"
    Hotel ||--o{ Customer : owns
    Hotel ||--o{ Table : owns
    Hotel ||--o{ Reservation : owns
    Hotel ||--o{ WaitlistEntry : owns
    Hotel ||--o{ Order : owns
    Hotel ||--o{ Bill : owns
    Hotel ||--o{ Room : owns
    Hotel ||--o{ Booking : owns
    Hotel ||--o{ RoomFolio : owns
    Hotel ||--o{ MenuItem : owns
    Hotel ||--o{ InventoryItem : owns
    Hotel ||--o{ Vendor : owns
    Hotel ||--o{ PurchaseOrder : owns
    Hotel ||--o{ GoodsReceiptNote : owns
    Hotel ||--o{ Hall : owns
    Hotel ||--o{ PrivateEvent : owns
    Hotel ||--o{ CashShift : owns
    Hotel ||--o{ GuestFeedback : owns
    Hotel ||--o{ AuditLog : "hotelId"

    Table ||--o{ Reservation : "tableId"
    Table ||--o{ Order : "tableId"
    Table ||--o{ Bill : "tableId"

    Customer ||--o{ Order : "customerId"
    Customer ||--o{ Bill : "customerId"
    Customer ||--o{ Booking : "customerId"

    Room ||--o{ Booking : "roomId"
    Room ||--o{ RoomFolio : "roomId"
    Room ||--o{ Order : "roomId"
    Booking ||--|| RoomFolio : "bookingId"
    Booking ||--o{ Order : "bookingId"
    Booking ||--o{ Bill : "bookingId"

    Order }o--o{ MenuItem : "items.menuItemId"
    Order }o--o| Bill : "orderIds"
    Bill }o--o| RoomFolio : "billIds"

    Vendor ||--o{ PurchaseOrder : "vendorId"
    Vendor ||--o{ GoodsReceiptNote : "vendorId"
    PurchaseOrder ||--o{ GoodsReceiptNote : "purchaseOrderId"
    PurchaseOrder }o--o{ InventoryItem : "lineItems.inventoryItemId"
    GoodsReceiptNote }o--o{ InventoryItem : "lineItems.inventoryItemId"

    Hall }o--o{ PrivateEvent : "hallIds"
    PrivateEvent }o--o{ MenuItem : "menuItemIds"

    User ||--o{ CashShift : "openedBy / closedBy"
    User ||--o{ AuditLog : "targetUserId"
```

---

## 3. Duplicate / Drift Findings & Consolidation Actions

| Severity | Finding | Exact Evidence | Consolidation Action |
| :--- | :--- | :--- | :--- |
| **High** | **Split tax rule collections** (`event_taxes` vs `taxRules` + phantom `event_tax_rules`) — both store `TaxRule`. `EventRepository` silently falls back to `taxRules` if `event_taxes` is empty; `event_tax_rules` has a rule but zero code references. | `database_events.dart:13`, `event_repository.dart:166-197`, `database_seed.dart:99,698`, `firestore.rules:133,141,145` | Remove `event_tax_rules` from `firestore.rules`. Consolidate event tax overrides into `taxRules` with a `scope` field (e.g., `pos` / `events`) or formally document `event_taxes` as override-only and remove fallback ambiguity. |
| **High** | **Split `audit_logs`** — client & seed write to **root** `/audit_logs`, while `firestore.rules` defines both root `/audit_logs` and tenant `/hotels/{hotelId}/audit_logs` (unused). Cloud Functions skip `audit_logs` subcollection only. | `database_audit.dart:4`, `database_seed.dart:863`, `firestore.rules:339-343,352-359`, `functions/src/index.ts:60,65` | Pick one canonical path: migrate `DatabaseAudit` to `hotels/{hotelId}/audit_logs` (matching multi-tenant pattern) **or** delete the unused tenant rule at `firestore.rules:339-343`. Keep root `/audit_logs` only if cross-tenant superAdmin queries require it. |
| **Medium** | **Phantom rules with zero code references** (`event_bills`, `payments`). `Bill.payments[]` is embedded directly inside `bills/{docId}`. | `firestore.rules:161-165,166-170`, `billing_models.dart:188-415` | Remove unused `match /payments/{docId}` and `match /event_bills/{docId}` rules from `firestore.rules` (default-deny already protects them). |
| **Medium** | **Legacy RTDB rules file** still in repo root. Cloud Firestore is the sole active database. | `database.rules.json:1-6` (all `false`) | Keep locked as-is or remove from `firebase.json` during next infra cleanup; never add RTDB paths. |
| **Medium** | **Direct `FirebaseFirestore.instance` access bypassing `DatabaseService` / Repositories** in UI screens and Cubits (violates `UI -> Cubit -> Repository -> Service`). | `shift_closing_screen.dart:200-203,253-256,328-331`, `feedback_screen.dart:246-249,465-468,486-489`, `reservation_cubit.dart:109,112,406-408,540-542`, `event_cubit.dart:161-164` | Move `cash_shifts`, `feedback`, `reservations`, `waitlist` queries into `DatabaseService` extensions or dedicated repositories. |
| **Low** | **`users` collection doubles as both Owners and Staff** (no separate `staff` collection). Role filtering happens at query time (`role == 'owner'`). | `database_users.dart:4,113,127`, `event_repository.dart:116` | Expected design (single auth UID source of truth). Ensure all staff queries filter `isDeleted == false` and `hotelId` consistently. |
| **Low** | **`BaseFirestoreRepository` defaults to root collections** (`firestore.collection(collectionPath)`). `EventRepository` passes `collectionPath: 'events'` to `super` but overrides methods with `_hotelCol(hotelId, ...)`. Calling inherited `create()`/`update()` would hit root `/events` (denied by rules). | `base_firestore_repository.dart:24`, `event_repository.dart:9,16,96` | Refactor `BaseFirestoreRepository` to require `hotelId` or `collectionRef(hotelId)` so subclasses cannot accidentally call root paths. |
| **Low** | **Write-only `point_redemptions`** — `savePointRedemption()` exists but has no stream/get reader or UI consumer yet. | `database_loyalty.dart:9,60` | Add reader method + customer history view when loyalty redemption ledger is built, or remove if embedded in `Bill`. |
| **Low** | **`cleanup_seed.js` omits 6 newer subcollections** (`attendance`, `notifications`, `reservations`, `waitlist`, `cash_shifts`, `feedback`). | `scripts/cleanup_seed.js:23-53` | Add those collections to `TENANT_SUBCOLLECTIONS` if future seed scripts populate them. |
