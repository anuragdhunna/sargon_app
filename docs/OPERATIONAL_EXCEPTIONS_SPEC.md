# Operational Exceptions Spec — 57 Real-World Scenarios

> Compact reference mapping real-world restaurant & hotel exceptions to `sargon_app` status, invariants, and DB rules.
> **Last Updated:** 2026-12-31

## Built Today (Current Sprint)

| # | Scenario | Implementation |
| :-: | :--- | :--- |
| 1 | Table transfer (active orders) | `OrderCubit.transferOrdersToTable()` + `TableDashboardScreen` quick action dialog |
| 3 | Pax count update mid-dining | `OrderCubit.updateOrderPax()` with `PAX_UPDATED` audit log |
| 6 | Safe item cancellation (post-KOT) | `OrderCubit.cancelOrderItem()` — soft `KdsStatus.cancelled` + reason note, never deletes fired items |
| 14 | Split payment (mixed methods) | `PaymentDialog` split chips (`÷2`, `÷3`, `÷4`, `÷6`) + live remaining balance preview |
| 30 | Unpaid balance at room checkout | `GuestDetailsDialog` warns via `BillingCubit` bills (`remainingBalance > 0`) with manager override audit |
| 35 | Event pax revision | `EventDetailsScreen` Revise Pax dialog with live subtotal delta preview + `EVENT_PAX_REVISED` audit |
| 40 | Safe event cancellation | `EventDetailsScreen` Cancel Event → `EventStatus.archived` + reason note (never deletes) + `EVENT_CANCELLED` audit |

## Built (Batch 2)

| # | Scenario | Implementation |
| :-: | :--- | :--- |
| 7 | Item modification (post-KOT notes) | `OrderCubit.modifyOrderItemNotes()` ([order_cubit.dart](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/lib/features/orders/logic/order_cubit.dart)) + overflow menu in [kds_item_row.dart](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/lib/features/orders/presentation/kitchen/widgets/kds_item_row.dart) (`[MODIFIED: ...]`, audited `ITEM_MODIFIED`) |
| 12 | Remake / rework spoiled dish | `OrderCubit.remakeOrderItem()` ([order_cubit.dart](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/lib/features/orders/logic/order_cubit.dart)) + overflow menu in [kds_item_row.dart](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/lib/features/orders/presentation/kitchen/widgets/kds_item_row.dart) (₹0 `fired` replacement + `[REMAKE_REQ: ...]`, audited `ITEM_REMAKE`) |
| 20 | Discount approval guard | `DiscountGuard` ([discount_guard.dart](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/lib/core/auth/discount_guard.dart)) — `maxAllowedPercent`, `canApplyPercent`, `requiredApproverLabel` (configurable `waiterMax = 5`, `managerMax = 15`) |
| 28 | QR idempotency guard | `CustomerOrderCubit.placeOrder()` ([customer_order_cubit.dart](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/lib/features/customer_ordering/presentation/cubit/customer_order_cubit.dart)) — `_isSubmitting` in-flight guard + 10s duplicate cart signature check |
| 41 | Event equipment conflicts | `EventCubit.checkEquipmentConflicts()` ([event_cubit.dart](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/lib/features/events/logic/event_cubit.dart)) — detects overlapping active events sharing `selectedFeatureIds` or `customAddOns` |

---

## 57-Scenario Status Matrix

Status legend: `Done` · `Built Today` · `Built (Batch 2)` · `P0 Next` · `P1` · `P2`

### A. Table & Guest Movement (1–5)

| # | Scenario | Status | Notes |
| :-: | :--- | :---: | :--- |
| 1 | Guest moves table after ordering | `Built Today` | Preserves `kdsStatus`, timestamps, prices; marks old table `cleaning` |
| 2 | Merge two occupied tables | `P0 Next` | Move all active orders onto primary table; link `joinedTableIds` |
| 3 | Pax increases / decreases mid-dining | `Built Today` | Clamped `>= 1`, audited via `PAX_UPDATED` |
| 4 | Split one table into two separate tables | `P1` | Reassign selected `orderIds`/items to target table |
| 5 | Table cleaning / turn-back lifecycle | `Done` | `occupied` → `billed` → `cleaning` auto-creates checklist → `available` |

### B. Order & KDS Exceptions (6–13)

| # | Scenario | Status | Notes |
| :-: | :--- | :---: | :--- |
| 6 | Cancel item after KOT fired | `Built Today` | `KdsStatus.cancelled`, appends `[CANCELLED: reason]`, reverts stock only if `fired` |
| 7 | Modify item / allergen note after send | `Built (Batch 2)` | `OrderCubit.modifyOrderItemNotes()` ([order_cubit.dart](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/lib/features/orders/logic/order_cubit.dart)) + [kds_item_row.dart](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/lib/features/orders/presentation/kitchen/widgets/kds_item_row.dart); preserves original note with `[MODIFIED: ...]`, audited `ITEM_MODIFIED` |
| 8 | Re-fire / remake spoiled dish | `P1` | Clone item with `refire: true` + waste reason; zero charge |
| 9 | Hold & fire course later | `Done` | `OrderCubit.fireCourses()` batch updates course items |
| 10 | Rush / priority ticket bump | `P1` | Flag ticket priority on KDS without changing timestamps |
| 11 | Out-of-stock (86) mid-shift | `P0 Next` | Disable menu item ordering + notify open waiters |
| 12 | Same-table repeat round (order merge) / Remake & rework | `Built (Batch 2)` | Remake/Rework: `OrderCubit.remakeOrderItem()` ([order_cubit.dart](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/lib/features/orders/logic/order_cubit.dart)) + [kds_item_row.dart](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/lib/features/orders/presentation/kitchen/widgets/kds_item_row.dart) (₹0 replacement, `[REMAKE_REQ: ...]`, audited `ITEM_REMAKE`). Repeat-round merge remains `Done` |
| 13 | Batch KDS status transitions | `Done` | `OrderCubit.batchUpdateItemKdsStatus()` single Firestore write |

### C. Billing, Tax & India Compliance (14–23)

| # | Scenario | Status | Notes |
| :-: | :--- | :---: | :--- |
| 14 | Split payment (Cash + UPI + Card) | `Built Today` | Split chips + `remainingBalance` tracker in `PaymentDialog` |
| 15 | Separate bills by seat / item | `P0 Next` | Subset `orderIds`/items into independent `Bill` docs |
| 16 | Dynamic CGST / SGST / IGST calculation | `Done` | `DiscountCalculator.calculateTaxSummary()` + `taxRules` |
| 17 | Service charge opt-out with reason | `Done` | `serviceChargeRemovedBy` + `serviceChargeRemovalReason` on `Bill` |
| 18 | Offer / happy hour / loyalty redemption | `Done` | `ApplyOfferDialog`, `offers`, `loyalty_tiers`, `point_redemptions` |
| 19 | Manual discount approval tiers | `P0 Next` | Enforce configurable thresholds table below |
| 20 | Discount approval guard / Void settled bill | `Built (Batch 2)` | Discount approval helper: `DiscountGuard` ([discount_guard.dart](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/lib/core/auth/discount_guard.dart)) (`maxAllowedPercent`, `canApplyPercent`, `requiredApproverLabel`). Original void/reopen settled bill remains `P1` |
| 21 | Complimentary (NC) table / item | `P1` | Zero-revenue tax handling + manager approval + audit |
| 22 | GST invoice number sequencing & B2B GSTIN | `P1` | Atomic monotonic counter per financial year |
| 23 | Cash drawer shift close & discrepancy | `P2` | Expected vs counted cash reconciliation |

### D. QR Self-Ordering (24–28)

| # | Scenario | Status | Notes |
| :-: | :--- | :---: | :--- |
| 24 | Guest browses menu & places order via QR | `Done` | `customer_ordering` module synced to KDS |
| 25 | Duplicate tap / flaky network order submit | `P0 Next` | Client `idempotencyKey` checked before creating order |
| 26 | Closed / occupied-mismatch table QR scan | `P1` | Validate active session token before accepting order |
| 27 | Waiter approval gate for high-value QR order | `P2` | Optional hotel setting before KDS auto-fire |
| 28 | QR idempotency / Pay-at-table QR settlement | `Built (Batch 2)` | QR idempotency: `_isSubmitting` guard + 10s duplicate cart signature check in `placeOrder()` ([customer_order_cubit.dart](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/lib/features/customer_ordering/presentation/cubit/customer_order_cubit.dart)). Original pay-at-table settlement remains `P2` |

### E. Rooms & Front Desk (29–34)

| # | Scenario | Status | Notes |
| :-: | :--- | :---: | :--- |
| 29 | Post restaurant bill to room folio | `Done` | `PaymentMethod.billToRoom` excluded from `Bill.paidAmount` |
| 30 | Guest checks out with unpaid bills | `Built Today` | Warning dialog with `Cancel`, `View Folio`, `Checkout Anyway` (audited) |
| 31 | Room move mid-stay | `P0 Next` | Migrate active `bookingId` folio & open room-service orders |
| 32 | Early check-in / late checkout fee | `P1` | Configurable fee line item on room folio |
| 33 | Split room folio (company vs personal) | `P1` | Separate invoices for GST corporate billing |
| 34 | Walk-in / no-show / cancellation policy | `P2` | Deposit forfeiture & automated room release |

### F. Private Events & Banquets (35–45)

| # | Scenario | Status | Notes |
| :-: | :--- | :---: | :--- |
| 35 | Event pax revision (+ / − guests) | `Built Today` | Live subtotal delta preview + `EVENT_PAX_REVISED` audit |
| 36 | Multi-hall booking & conflict detection | `Done` | Aggregate capacity + real-time overlap check |
| 37 | Event vendor PO cost sync to billing | `Done` | `event_pos` linked into event pricing |
| 38 | Event incident logging & cost impact | `Done` | `event_incidents` with financial assessment |
| 39 | Live quote estimator (base + per-pax) | `Done` | `event.pricing.computeSubtotal(...)` |
| 40 | Cancel event safely (preserve history) | `Built Today` | `EventStatus.archived` + `[CANCELLED: reason]`, never deletes |
| 41 | Event equipment conflicts / Partial advance deposit | `Built (Batch 2)` | `EventCubit.checkEquipmentConflicts()` ([event_cubit.dart](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/lib/features/events/logic/event_cubit.dart)) warns on overlapping active events sharing `selectedFeatureIds` or `customAddOns`. Original partial advance deposit remains `P1` |
| 42 | Hall swap due to maintenance / weather | `P1` | Conflict check + capacity warning + audit log |
| 43 | Event overtime / extra hour billing | `P2` | Append surcharge line item without rewriting quote |
| 44 | Post-event damage deposit refund/deduction | `P2` | Tie to `event_incidents` financial impact |
| 45 | Catering menu finalization lock | `P2` | Freeze snapshot N hours before start |

### G. Inventory & Procurement (46–50)

| # | Scenario | Status | Notes |
| :-: | :--- | :---: | :--- |
| 46 | Atomic stock deduction / adjustment | `Done` | `runTransaction` in `database_inventory.dart` |
| 47 | Partial goods receipt against PO | `P0 Next` | Track received vs ordered qty per line item |
| 48 | Recipe-based ingredient deduction on KOT | `P1` | Idempotent deduction keyed by `orderItemId` |
| 49 | Spoilage / wastage / staff meal log | `P1` | Separate reason codes so COGS stays honest |
| 50 | Low-stock alert & auto-draft PO | `P2` | Threshold rule per vendor/item |

### H. Staff, Security & Operations (51–57)

| # | Scenario | Status | Notes |
| :-: | :--- | :---: | :--- |
| 51 | Multi-tenant hotel isolation | `Done` | `belongsToHotel()` + `getBaseQuery(hotelId)` + global deny |
| 52 | Immutable audit trail for exceptions | `Done` | `audit_logs` write-only (`update, delete: if false`) |
| 53 | Role-scoped Firestore & RTDB lockdown | `Done` | `firestore.rules` RBAC + legacy RTDB deny-all |
| 54 | Attendance & staff shift tracking | `Done` | Self-scoped attendance rules + manager override |
| 55 | Manager PIN override for sensitive actions | `P0 Next` | Required for >threshold discounts, unpaid checkout, void |
| 56 | Offline / reconnect conflict handling | `P1` | Queue + idempotency key on retries |
| 57 | Shift handover summary & open alerts | `P2` | Digest of unpaid tables, held orders, low stock, open incidents |

### Special Guest Requirements (Cross-Cutting)

- **Allergies / dietary flags** (`nut-free`, `jain`, `vegan`, `no onion/garlic`): store on `OrderItem.notes` (upgrade to structured tags in P1) and highlight prominently on KDS.
- **Occasions** (`birthday`, `anniversary`, `VIP`): capture on `Order` notes and `Event` notes; never drop during table transfers.

---

## Core Entity Model & Evolution

Current schema (do **not** duplicate models; all live in `lib/core/models/`):
- `Table` (`table_mgmt`): physical asset (`status`, `capacity`, `joinedTableIds`).
- `Order` (`order_model.dart`): kitchen tickets + `items[]` + `tableId` / `roomId` / `bookingId` + `pax`.
- `Bill` (`billing_models.dart`): financial aggregate (`orderIds[]`, `taxSummary`, `discounts[]`, `payments[]`, `paidAmount` excluding `PaymentMethod.billToRoom`).

> **Evolution Note (`DiningSession`)**: When split-by-seat (#15) and multi-table merges (#2) land in P0 Next, introduce a thin `DiningSession` wrapper (`id`, `hotelId`, `tableIds[]`, `pax`, `orderIds[]`, `billIds[]`, `openedAt`, `closedAt`) so physical seating changes never rewrite financial `Bill` history or `Order` kitchen timestamps.

### Independent Status Lifecycles

- **OrderItem (`KdsStatus`)**: `pending` → `fired` → `preparing` → `ready` → `served` (side exit: `cancelled` — never deleted after `fired`).
- **Table (`TableStatus`)**: `available` → `occupied` → `billed` → `cleaning` → `available`.
- **Bill (`PaymentStatus`)**: `pending` → `partiallyPaid` → `paid` (or `refunded` / `voided` via owner action).

These three lifecycles are **decoupled**: moving a table does not reset `KdsStatus`; posting `billToRoom` does not mark a `Bill` as `paidAmount`-settled.

---

## 6 Database Rules (Non-Negotiable)

1. **No Hard Deletes**: Soft-delete via `isDeleted: true`, `KdsStatus.cancelled`, or `EventStatus.archived`. Query filters must exclude `isDeleted == true`.
2. **Snapshots on Write**: Persist unit price, tax breakdown, and discount amounts on `OrderItem` / `BillTaxSummary` at write time — never recompute historical bills from live menu prices.
3. **Separate Physical & Financial**: Physical state (`Table`, `Room`) never mutates financial totals (`Bill`, `BillPayment`). `billToRoom` is a folio transfer, **excluded** from `Bill.paidAmount`.
4. **Transactions for Contended Writes**: Use Firestore `runTransaction` for inventory quantities, counters, and financial balances.
5. **Idempotency**: Guard QR order submits, stock deductions, and payment webhooks against duplicate retries using deterministic keys.
6. **Immutable Audit Trail**: Every operational exception logs via `AuditService().log(...)` to `audit_logs` (rules enforce `allow update, delete: if false`).

---

## Configurable Discount Approval Thresholds

Business rules must be stored in hotel settings (never hardcoded in UI):

| Discount Range | Approver Role | Required Action |
| :---: | :--- | :--- |
| `0% – 5%` | Waiter | Allowed with reason note |
| `5% – 15%` | Manager | Manager PIN / approval + audit log |
| `> 15%` | Owner / Super Admin | Owner approval + mandatory reason + audit log |

---

## Scenario-Driven Test Checklist

- [ ] `OrderCubit.transferOrdersToTable`: moves active orders only, preserves `kdsStatus`/timestamps/prices, updates both tables, writes `TABLE_TRANSFER` audit log.
- [ ] `OrderCubit.cancelOrderItem`: never deletes fired items, marks `KdsStatus.cancelled`, appends reason note, reverts stock only when status was `fired`, writes `ITEM_CANCELLED` audit log.
- [ ] `OrderCubit.updateOrderPax`: clamps pax `>= 1`, writes `PAX_UPDATED` audit log.
- [ ] `Bill.paidAmount`: excludes `PaymentMethod.billToRoom`; `remainingBalance` stays accurate on mixed Cash + UPI + Card + Room Folio.
- [ ] `PaymentDialog`: split chips (`÷2`, `÷3`, `÷4`, `÷6`) compute exact 2-decimal amounts from `remainingBalance`.
- [ ] `GuestDetailsDialog`: detects unpaid `Booking` bills, warns before checkout, logs manager override on `Checkout Anyway`.
- [ ] `EventDetailsScreen`: pax revision updates `expectedPax` with accurate subtotal delta; cancel sets `EventStatus.archived` without deleting.
- [ ] Static harness check: `python3 scripts/harness/scenario_check.py` exits `0`.
