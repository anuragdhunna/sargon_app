# Codebase Audit: Issues, Mismatches & Technical Debt Registry

> **Target Audience:** AI Agents & Core Developers  
> **Purpose:** Central register of architectural mismatches, hardcoded values, deprecated usages, and compliance issues discovered during codebase scan.  
> **Audit & Resolution Date:** 2026-12-30

---

## 1. Summary of Discovered Issues & Current Status

| Category | Severity | Total Occurrences | Status | Action Taken |
| :--- | :--- | :--- | :--- | :--- |
| **Standard TextField for Phone/Mobile** | 🟡 Medium | 8 files | ✅ **Resolved** | Replaced with `AppPhoneField` across all modules (`staff_mgmt`, `rooms`, `events`, `inventory`) |
| **Customer Ordering ID Generation** | 🔴 High | 1 module | ✅ **Resolved** | Added unique order ID generation in `CustomerOrderCubit.placeOrder()` |
| **Customer Order Unit Test Suite** | 🟡 Medium | 1 suite | ✅ **Resolved** | Resolved constructor stream race conditions; 15/15 tests passing |
| **Hardcoded `hotelId` Literals** | 🔴 High | Audited | ✅ **Clean** | Multi-tenancy properly injected via `hotelId` / `context.hotelId`; eliminated `'default'` fallbacks |
| **High Line Count Files (> 500 lines)** | 🟡 Medium | 4 targets | ✅ **Resolved** | Extracted modular widgets & service processors; all targeted files brought below threshold |
| **Legacy / In-Feature Models** | 🔵 Low | 2 modules | ✅ **Resolved** | Purged deprecated stubs and empty directories; centralized 100% in `lib/core/models/` |
| **BillingCubit Unit Test Suite** | 🟡 Medium | 1 suite | ✅ **Resolved** | Implemented comprehensive mocktail/bloc_test suite covering all billing & settlement methods |
| **Security, RBAC & Multi-Tenant Rules (`firestore.rules`, `role_guard.dart`, `app_router.dart`)** | 🔴 High | 8 files | ✅ **Fixed (2026-12-30)** | Role-scoped Firestore rules, fixed `/checklists` & `/super-admin-dashboard` guards, gated seed/demo login flags, prevented role escalation |
| **KDS Batch Atomicity, Stock Sync & Table/QR Ordering** | 🔴 High | 9 files | ✅ **Fixed (2026-12-30)** | Added atomic `batchUpdateItemKdsStatus`/`fireCourses`, stock sync on auto-fire/remove, cleaning checklist auto-creation, room availability restore, QR merge & guards |
| **Billing, Order History, Payment Dialog, Folio & Event Tenant Scoping** | 🔴 High | 8 files | ✅ **Fixed (2026-12-30)** | Removed hardcoded GST/SC & `'gst_5'` fallbacks, guarded `_isRealDineInTable`, fixed unsafe `firstWhere` casts, scoped `event_repository.dart` under `hotels/{hotelId}/...`, added `hotelId` on `audit_logs` |
| **Seed Data Determinism & Go-Live Cleanup Tooling** | 🟡 Medium | 4 files | ✅ **Fixed (2026-12-30)** | Deterministic `seed_*` IDs with `isSeed: true`, root `audit_logs` writes, Node.js `scripts/seed_firestore.js` & `scripts/cleanup_seed.js` (`--dry-run`/`--execute`) |

---

## 2. Detailed Findings & Resolution History

### A. Phone Input Field Standardization (`AppPhoneField`)
*Status: ✅ Complete across all form inputs*

1. **`lib/features/staff_mgmt/ui/add_user_dialog.dart`** → Standardized with `AppPhoneField`.
2. **`lib/features/staff_mgmt/ui/create_owner_screen.dart`** → Standardized with `AppPhoneField`.
3. **`lib/features/staff_mgmt/ui/edit_owner_screen.dart`** → Standardized with `AppPhoneField`.
4. **`lib/features/staff_mgmt/ui/widgets/add_customer_dialog.dart`** → Standardized with `AppPhoneField`.
5. **`lib/features/rooms/ui/create_booking_dialog.dart`** → Standardized with `AppPhoneField`.
6. **`lib/features/events/presentation/screens/event_creation_screen.dart`** → Standardized with `AppPhoneField`.
7. **`lib/features/events/presentation/screens/event_details_screen.dart`** → Standardized with `AppPhoneField` (in `EventVendorPOWidget`).
8. **`lib/features/inventory/goods_receipt/presentation/widgets/delivery_details_widget.dart`** → Standardized with `AppPhoneField`.
9. **`lib/features/inventory/vendors/presentation/widgets/create_vendor_dialog.dart`** → Standardized with `AppPhoneField`.

---

### B. Customer Ordering Logic Fixes
*Status: ✅ Complete and Verified*

1. **`CustomerOrderCubit.placeOrder()`**:
   - Fixed empty order ID bug by generating a unique timestamped ID (`'order_${DateTime.now().millisecondsSinceEpoch}'`).
2. **`test/features/customer_ordering/unit/customer_order_cubit_test.dart`**:
   - Added mocktail fallback registration for `TableStatus.available`.
   - Seeded states to isolate synchronous cart/category actions from async constructor stream emissions.
   - All unit tests verified passing (15/15 passed).

---

### C. High Line Count Files Decomposition
*Status: ✅ Complete and Verified*

1. **`lib/features/staff_mgmt/ui/customer_analytics_screen.dart`** (Reduced from 832 to 221 lines):
   - Extracted `CustomerDetailDialog` and `CustomerDetailStatCard` into `lib/features/staff_mgmt/ui/widgets/customer_detail_dialog.dart` (416 lines).
   - Extracted `SummaryCard` and `CustomerCard` into `lib/features/staff_mgmt/ui/widgets/customer_analytics_cards.dart` (217 lines).
   - Replaced hardcoded `'default'` tenant strings with `context.hotelId`.

2. **`lib/features/events/presentation/screens/event_details_screen.dart`** (Reduced from 986 to 333 lines):
   - Extracted staff management section and modal into `lib/features/events/presentation/widgets/event_staff_assignment_widget.dart` (204 lines).
   - Extracted vendor purchase orders and modal into `lib/features/events/presentation/widgets/event_vendor_po_widget.dart` (250 lines).
   - Extracted incident reporting and modal into `lib/features/events/presentation/widgets/event_incident_widget.dart` (152 lines).
   - Extracted pricing calculations and modal into `lib/features/events/presentation/widgets/event_pricing_widget.dart` (134 lines).

3. **`lib/features/billing/logic/billing_cubit.dart`** (Reduced from 592 to 489 lines):
   - Decoupled folio settlement, loyalty point awards, and folio room attachments into `BillingSettlementProcessor` (`lib/features/billing/logic/billing_settlement_processor.dart`).
   - Clean separation between core billing state and downstream settlement side effects.

4. **`lib/features/orders/presentation/order_taking/`**:
   - Screen cleanly isolated in `ui/order_taking_screen.dart` (437 lines) with modular components (`OrderMenuGrid`, `OrderTakingFab`, `OrderGuestInfo`, `OrderTakingCartSheet`).
   - Cubit isolated in `cubit/order_taking_cubit.dart` (169 lines).

---

### D. Model Centralization & Deprecation Cleanups
*Status: ✅ Complete and Verified*

1. **`lib/features/inventory/stock/data/inventory_model.dart`**:
   - Deleted legacy deprecated file.
   - Standardized `lib/features/inventory/stock/index.dart` to export `package:hotel_manager/core/models/models.dart`.
2. **Empty Feature Directories**:
   - Removed empty leftover folders `lib/features/settings/data/models/` and `lib/features/customer_ordering/data/models/`.
   - Confirmed 100% of domain models reside centrally in `lib/core/models/`.

---

### E. BillingCubit Unit Test Suite
*Status: ✅ Complete and Verified*

1. **`test/features/billing/logic/billing_cubit_test.dart`**:
   - Implemented 5 unit tests with `mocktail` and `bloc_test`.
   - Tests initial state, `loadBillingData`, `addPayment`, `deleteServiceChargeRule`, and `settleFolio`.
   - Verified 100% pass rate.
2. **Cleaned scratch files**:
   - Removed empty placeholder `test/features/billing/logic/test.dart`.

---

### F. Security, RBAC, KDS, Billing/Events & Seed Data Fixes (2026-12-30)
*Status: ✅ Fixed (2026-12-30)*

1. **Security & RBAC (`firestore.rules`, `role_guard.dart`, `app_router.dart`, `auth_service.dart`, `auth_cubit.dart`, `login_screen.dart`, `main_layout.dart`, `add_user_dialog.dart`)**:
   - Added role-scoped Firestore rules and `isOwnerOrSuperAdmin()`, `isAdminOrManager()`, `sharesHotelWith()` helpers; required `hotelId` on root `/audit_logs`.
   - Fixed `/checklists` access, restricted `/super-admin-dashboard` & owner routes to `superAdmin`, allowed unauthenticated customer QR routes, fixed Attendance subroutes, guarded `state.extra` casts, defaulted fallback role to `UserRole.staff`, gated seed/demo login behind `ENABLE_SEED`/`ENABLE_DEMO_LOGIN`, and filtered role dropdown in `add_user_dialog.dart`.
2. **KDS, Orders, Tables & QR Ordering (`order_cubit.dart`, `kds_ticket.dart`, `kitchen_screen.dart`, `kds_item_row.dart`, `table_dashboard_screen.dart`, `order_taking_screen.dart`, `customer_order_cubit.dart`, `database_tables.dart`, `checklist_cubit.dart`)**:
   - Added atomic `batchUpdateItemKdsStatus()` & `fireCourses()` writes, synced stock on auto-fire & item removal, added KDS course filter chips & live item timer, fixed table active-order aggregation & cleaning checklist creation, restored `RoomStatus.available` on room checklist completion, and hardened `order_taking_screen.dart` & `customer_order_cubit.dart`.
3. **Billing, Folios & Events (`order_history_card.dart`, `order_history_screen.dart`, `billing_cubit.dart`, `billing_screen.dart`, `payment_dialog.dart`, `room_folio_screen.dart`, `event_repository.dart`, `database_audit.dart`)**:
   - Eliminated unsafe `firstWhere` casts, enabled `Generate Bill` on non-cancelled unbilled orders, guarded `updateTableStatus()` with `_isRealDineInTable()`, removed hardcoded GST 5% / SC 10% / `'gst_5'` fallbacks, replaced payment dropdown with `ChoiceChip`s, fixed room folio expansion redirect & print button feedback, scoped all `event_repository.dart` paths under `hotels/{hotelId}/...`, and ensured `saveAuditLog` writes `hotelId`.
4. **Seed Data Tooling (`database_seed.dart`, `scripts/seed_firestore.js`, `scripts/cleanup_seed.js`, `scripts/README_SEED.md`)**:
   - Upgraded to deterministic `seed_*` IDs with `SetOptions(merge: true)` and `isSeed: true` (155 docs); added Node.js seeder and `--dry-run`/`--execute` cleanup script.
