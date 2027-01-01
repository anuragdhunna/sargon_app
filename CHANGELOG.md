# Changelog

All notable changes to **Sargon App** are documented in this file.

## [Unreleased] — 2027-01-01 (Go-Live Modules, Theme & Polish)

- **Go-Live Modules** — Shipped Table Reservations & Waitlist (overlap checks, smart table fit, `No-Show` time guard), Food Costing & Menu Engineering (auto-computed dish cost, gross profit, food-cost %, menu matrix, search & live costing in menu form), Shift Start/Close & Daily Cash Reconciliation (2-step expected vs counted cash drawer flow), and QR-only Guest Feedback (public submit vs staff read-only inbox with `< 3` rating manager alerts).
- **Theme & UI Consistency** — Unified `terracottaLinen` palette across the app (eliminating purple `#4F46E5` clash), redesigned compact room tiles with full category pills, and removed the inline `_getStatusColor()` wrapper in `table_dashboard_screen.dart` to call `tableStatusColor(table.status)` directly.
- **CRM Auto-Upsert & Customer Pickers** — Added pre-populated existing Customer dropdowns in Reservations, Waitlist, and Rooms `CreateBookingDialog`; hid duplicate Name/Phone fields when an existing customer is selected.
- **Shared Components** — Added `AppDateTimePicker` (mandatory empty date/time on reservations, no auto-fill), `ReasonPickerDialog` (mandatory reason chips for cancellations/exceptions), and `+91` phone normalization/validation in `AppPhoneField`.
- **Verification & Live Deploy** — Updated `rooms_screen_test.dart` (94/94 tests green), ran `scenario_check.py --strict` and `quick_links.py`, and deployed web build to `https://sargon-25f65.web.app`.

## [Unreleased] — 2026-12-31 (Operational Exceptions — Batch 2)

- **Scenario #7 (Item Modification) & #12 (Remake/Rework)** — `lib/features/orders/logic/order_cubit.dart`, `lib/features/orders/presentation/kitchen/widgets/kds_item_row.dart`: Added `OrderCubit.modifyOrderItemNotes()` (preserves original note with `[MODIFIED: ...]`, logs `ITEM_MODIFIED`) and `OrderCubit.remakeOrderItem()` (flags `[REMAKE_REQ: ...]`, queues ₹0 `fired` replacement item, logs `ITEM_REMAKE`). Added compact `PopupMenuButton` (`Modify Notes`, `Remake Item`, `Cancel Item`) on non-cancelled rows in `kds_item_row.dart`.
- **Scenario #20 (Discount Approval Guard)** — `lib/core/auth/discount_guard.dart`: Added pure `DiscountGuard` helper (`maxAllowedPercent`, `canApplyPercent`, `requiredApproverLabel`) with configurable `waiterMax` (`5%`) and `managerMax` (`15%`) thresholds.
- **Scenario #28 (QR Idempotency)** — `lib/features/customer_ordering/presentation/cubit/customer_order_cubit.dart`: Added `_isSubmitting` in-flight guard and 10s duplicate cart signature check in `placeOrder()` to prevent duplicate QR order submissions.
- **Scenario #41 (Event Equipment Conflicts)** — `lib/features/events/logic/event_cubit.dart`: Added `checkEquipmentConflicts(PrivateEvent candidate)` to warn when overlapping active events share `selectedFeatureIds` or `customAddOns` (case-insensitive).
- **Docs** — Updated `docs/OPERATIONAL_EXCEPTIONS_SPEC.md` marking Scenarios #7, #12, #20, #28, and #41 as `Built (Batch 2)` with source links.

## [Unreleased] — 2026-12-30

### Security & RBAC
- **`firestore.rules`**: Added `isOwnerOrSuperAdmin()`, `isAdminOrManager()`, and `sharesHotelWith(targetData)` helpers. Scoped `/users/{userId}` reads/creates/updates to prevent privilege escalation and cross-tenant writes. Replaced broad `/hotels/{hotelId}` subcollection write rules with role-scoped rules for sensitive config, financial records, events/halls, and immutable tenant `audit_logs`; restricted deletes via fallback to `admin`/`manager`. Required `hotelId` on root `/audit_logs/{logId}` creates.
- **`lib/core/auth/role_guard.dart`**: Restricted `/super-admin-dashboard`, `/owners`, `/create-owner`, `/edit-owner` to `superAdmin`; added `/checklists` access for `maintenance`, `security`, `staff`; added route rules for `/settings`, `/events`, `/customers`, `/order-history`, `/tables`, `/billing`, `/offers`, `/loyalty`, `/notifications`, and `/incidents`.
- **`lib/core/navigation/app_router.dart`**: Allowed unauthenticated access to customer QR ordering routes (`/customer/menu`, `/customer/cart`, `/customer/order-confirmation`); registered `SuperAdminDashboardScreen` inside `ShellRoute`; fixed nested Attendance subroutes to relative paths; guarded unsafe `state.extra` casts; notified router on `hotelId` changes.
- **`lib/core/services/auth_service.dart` & `lib/core/ui/main_layout.dart`**: Changed default fallback role from `owner` to `staff`; switched `MainLayout` to `context.watch<AuthCubit>()`.
- **`lib/features/auth/`**: Gated `_bootstrapDatabaseData` (`initializeDummyData`) behind `kDebugMode || ENABLE_SEED` in `auth_cubit.dart`, and gated Quick Login chips behind `kDebugMode || ENABLE_DEMO_LOGIN` in `login_screen.dart`.
- **`lib/features/staff_mgmt/ui/add_user_dialog.dart`**: Filtered role dropdown by current user's role to prevent privilege escalation while preserving existing role on edit; guarded async `mounted` checks.

### KDS, Orders, Tables & QR Ordering
- **`lib/features/orders/logic/order_cubit.dart` & `kds_ticket.dart`**: Added atomic `batchUpdateItemKdsStatus()` and `fireCourses()` (single Firestore write with `_deriveOrderStatus`). Deducted stock for auto-fired starters/drinks on `addOrder()` and only reverted stock on `removeItemFromOrder()` when `kdsStatus` is neither `pending` nor `cancelled`. Wired `KdsTicket` batch buttons to atomic methods.
- **`lib/features/orders/presentation/kitchen/`**: Fixed empty-state text contrast, added course filter chips, tuned ticket grid `childAspectRatio` (`1.95` → `0.9`), and converted `kds_item_row.dart` to a `StatefulWidget` with a 15s timer active only while `fired`/`preparing`.
- **`lib/features/table_mgmt/ui/table_dashboard_screen.dart` & `database_tables.dart`**: Filtered active orders by `paymentStatus != paid && status != cancelled` with summed totals, added `Reserved` filter chip, routed `cleaning` table taps to `ChecklistListScreen`, and auto-created table cleaning checklists with `tableCode` on transition to `TableStatus.cleaning`.
- **`lib/features/checklists/logic/checklist_cubit.dart`**: Restored `RoomStatus.available` update when a room cleaning checklist completes.
- **`lib/features/orders/presentation/order_taking/ui/order_taking_screen.dart`**: Guarded unsafe casts/lookups, removed hardcoded `'default'` `hotelId` fallback, and added `mounted` guards across async gaps.
- **`lib/features/customer_ordering/presentation/cubit/customer_order_cubit.dart`**: Blocked ordering on `billed`/`cleaning` tables, resolved `tableCode`, merged into existing pending table orders, and optionally deducted stock via `StockManagerService`.

### Billing, Folios & Events
- **`lib/features/orders/presentation/order_history/`**: Fixed unsafe `firstWhere(..., orElse: () => null as dynamic)` casts, filtered orders by `initialBookingId`, and enabled `Generate Bill` on any non-cancelled unbilled order with an unserved-items warning.
- **`lib/features/billing/logic/billing_cubit.dart` & `billing_screen.dart`**: Guarded `updateTableStatus()` with `_isRealDineInTable()` so room/takeaway orders do not modify table statuses. Removed silent hardcoded GST 5% / SC 10% defaults and swallowed `.catchError` fallbacks; emitted `BillingLoading` / `BillingLoaded` / `BillingError`. Eliminated `use_build_context_synchronously` and hardcoded `'gst_5'` fallback in `billing_screen.dart`.
- **`lib/features/orders/presentation/widgets/payment_dialog.dart`**: Replaced dropdown with one-tap `ChoiceChip`s for payment methods; fixed `billToRoom` loading/error/initial states and safe nullable booking lookup.
- **`lib/features/rooms/ui/room_folio_screen.dart`**: Removed auto-redirect on bill card expansion, added explicit `"View Linked Orders"` action, and replaced empty AppBar print callback with snackbar guidance.
- **`lib/features/events/data/repositories/event_repository.dart`**: Standardized all event collections under `hotels/{hotelId}/...` matching `DatabaseEvents` and `firestore.rules`, tracked `_lastHotelId`, and fixed `deleteHallFeature` targeting the wrong collection.
- **Events Module Overhaul (`docs/EVENTS_TASK_TRACKER.md`)**: Started phased overhaul (E1–E3) adding `EventPricing.computeSubtotal(pax)` & `perPaxRate` in `props`, backward-compatible `PrivateEvent` fields (`eventType`, `foodSource`, `foodNotes`, `customVenueName`, `seatingLayout`, `customAddOns`), `event_taxes`→`taxRules` fallback, `StreamSubscription` cleanup & `forceSave` conflict override in `EventCubit`, `updatedOn` fix in `DatabaseEvents`, real KPIs in `EventReportingScreen`, Indian hospitality quick-select UX (`event_quick_selectors.dart`), and error/search/filter/navigation polish across `EventListScreen`, `EventDetailsScreen`, and `EventBillingScreen`.
- **`lib/core/services/database/database_audit.dart`**: Ensured `saveAuditLog` explicitly writes `data['hotelId'] = log.hotelId` for root `audit_logs` rule validation.

### Seed Data & Tooling
- **`lib/core/services/database/database_seed.dart`**: Upgraded `initializeDummyData(hotelId)` with deterministic `seed_*` IDs, `SetOptions(merge: true)`, `isSeed: true` tags, root `audit_logs` writes with `hotelId`, and `hotelId` + `hotelIds` on all 11 staff user docs.
- **`scripts/seed_firestore.js`**, **`scripts/cleanup_seed.js`**, **`scripts/README_SEED.md`**: Added standalone Node.js `firebase-admin` seeding (155 showcase docs) and safe cleanup (`--dry-run` default, `--execute` required) with documentation.
