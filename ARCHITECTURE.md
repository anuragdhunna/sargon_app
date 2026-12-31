# Sargon App Architecture & Development Guidelines

> **Target Audience:** AI Agents & Developers
> **Purpose:** Source of Truth for Architecture, Modules, and Coding Standards.
> **Last Updated:** 2026-12-30

## 1. Architectural Overview

The application follows a **Feature-First, Clean Architecture** approach using **Flutter** and **Cubits** for state management.

### Core Principles
- **Separation of Concerns:** UI, Business Logic (Cubits), and Data (Repositories/Services) are strictly separated.
- **Modularity:** Features are isolated in `lib/features/`.
- **Reusability:** Shared UI components live in `lib/component/` or `lib/core/widgets/`.
- **Scalability:** Code is structured to support enterprise-level growth without tight coupling.

---

## 2. Directory Structure

```
lib/
├── component/          # Shared Design System (Buttons, Cards, Inputs, etc.)
│   ├── buttons/
│   ├── cards/
│   ├── inputs/
│   └── ...
├── core/               # Global core functionality
│   ├── auth/           # Authentication logic & guards
│   ├── models/         # ⭐ CENTRALIZED MODELS (all domain models)
│   ├── navigation/     # App routing
│   ├── services/       # Global services (Firebase, Auth, Database, etc.)
│   ├── ui/             # Main layouts, global UI wrappers
│   └── widgets/        # Global primitive widgets
├── features/           # Feature Modules (See Module Structure)
│   ├── auth/
│   ├── dashboard/
│   ├── inventory/
│   ├── orders/
│   ├── table_mgmt/     # Table seating, status, groups, pax intelligence
│   └── ...
├── theme/              # App Theme & Colors
├── firebase_options.dart  # Firebase configuration (auto-generated)
└── main.dart           # Entry point
```

---

## 3. Feature Module Structure

Every feature in `lib/features/` should follow this internal structure:

```
features/<feature_name>/
├── data/               # Data Layer
│   ├── datasources/    # API calls, local DB access
│   ├── models/         # JSON serialization (extends Domain Entities)
│   └── repositories/   # Repository implementations
├── domain/             # Domain Layer (Optional for simpler apps, but preferred)
│   ├── entities/       # Pure Dart classes
│   └── repositories/   # Repository interfaces
├── presentation/ (or ui/)
│   ├── cubit/          # State Management (Cubit + State)
│   ├── screens/        # Full page widgets (Scaffold)
│   └── widgets/        # Feature-specific widgets
└── <feature>_index.dart # Barrel file for clean exports (Optional)
```

**Note:** Some legacy modules might use `ui` directly containing screens and widgets. New refactors should prefer `presentation/screens` and `presentation/widgets`.

---

## 4. Existing Modules (Do Not Duplicate)

Before creating a new file, check if the functionality belongs to an existing module:

| Module | Description | Status |
| :--- | :--- | :--- |
| **attendance** | Employee attendance tracking | Active |
| **audit** | Audit logs and system checks | Active |
| **auth** | Authentication (Login, Role Guard) | Active |
| **checklists** | Operational checklists | Active |
| **dashboard** | Main landing screen, stats, widgets | Active |
| **incidents** | Incident reporting and management | Active |
| **inventory** | Stock, Goods Receipt, POs, Vendors | **Refactored** (Sub-modules: `stock`, `goods_receipt`, `purchase_orders`, `vendors`) |
| **orders** | Order taking, order history, KDS sync | **Enhanced**: Order merging for same table, overall order notes, responsive 3-column grid, real-time order history with KDS status |
| **performance** | Staff performance metrics | Active |
| **rooms** | Room management and status | **Refactored** (Cubit -> Repository pattern) |
| **staff_mgmt** | Staff profiles and customer analytics | **Refactored**: Modular analytics screen & dialogs, standardized `AppPhoneField` |
| **table_mgmt** | Table seating, status, groups, pax intelligence | Active |
| **billing** | Invoicing, taxes, offers, and payments | **Enhanced**: Dynamic tax/service charge, offer application, loyalty redemption, `BillingSettlementProcessor` |
| **offers** | Discount management, happy hours | Active |
| **loyalty** | Point earning and tier management | Active |
| **customers** | CRM, analytics, spending history | Active |
| **events** | Private Event Management, halls, POs, incidents | **Refactored**: Modular screen (< 400 lines) with dedicated staff, vendor PO, incident, and pricing widgets |
| **customer_ordering** | Customer-facing menu browsing and self-ordering via QR code or web | **New**: Menu browsing, cart management, order placement, KDS integration, table assignment |
| **reservations** | Table reservations & walk-in waitlist (`/reservations`) | **New**: Time/pax booking, overlap check, smart table fit, waitlist ETA |
| **inventory/food_costing** | Food costing & menu engineering (`/food-costing`) | **New**: Dish cost, gross profit, food-cost %, Stars/Plowhorses/Puzzles/Dogs |
| **billing/shift_closing** | Shift closing & cash reconciliation (`/shift-closing`) | **New**: Opening/expected/counted cash, variance reason, manager sign-off |
| **feedback** | QR guest feedback & low-rating alerts (`/feedback`) | **New**: Public 1–5 star QR submission, manager review & low-rating alerts |

### Order Module Features (Production-Ready)
- **Order Taking**: Refactored to Clean Architecture with dedicated `OrderTakingCubit`. Features responsive menu grid, category filtering, search, and reactive cart management.
- **Order Merging**: Auto-merges items for pending orders on same table (industry standard)
- **Order Notes**: Item-level notes + overall order-level notes (e.g., "Birthday", "Rush")
- **Digital KDS**: Production-grade Kitchen Display System refactored to Clean Architecture. Features ticket-based views, modular item status tracking (FIRE/PREP/READY/SERVE), and integrated performance analytics.
- **SLA Tracking**: Real-time monitoring of preparation times with delay alerts and progress bars.
- **Order Merging**: Auto-merges items for pending orders on same table (industry standard).
- **Course Intelligence**: Granular management of Starters, Mains, Desserts, and Drinks.
- **Pax Intelligence**: Guest count tracking per order for analytics and seating optimization.

### Customer Ordering Module Features (New)
- **Menu Browsing**: Customers can view menu items by category with images, descriptions, and prices
- **Cart Management**: Add/remove items, specify quantities, add special instructions/notes
- **QR Code & Web Access**: Access menu via QR code on tables or web URL for takeaway/delivery
- **Order Placement**: Submit orders directly to kitchen without waiter intervention
- **Table Assignment**: Orders linked to specific table via QR code or selected manually for walk-in
- **KDS Integration**: Orders appear instantly on Kitchen Display System for preparation
- **Order Tracking**: Customers can track order status via order number or token (optional)
- **Customization Support**: Handle modifications, allergies, and special dietary requests
- **Promotion Codes**: Apply valid discount/promotion codes to orders
- **Order Merging**: Auto-merges items for pending orders on same table (if applicable)
- **Guest Count Tracking**: Track number of customers per order for analytics
- **Order Notes**: Support for special requests (e.g., "Birthday", "Rush order", "Allergy alert")

---

## 5. Coding Standards & Rules (Strict)

### A. Naming Conventions
- **Files:** `snake_case.dart` (e.g., `user_profile_screen.dart`)
- **Classes:** `PascalCase` (e.g., `UserProfileScreen`)
- **Variables/Functions:** `camelCase` (e.g., `fetchUserData`)
- **Enums/Enum Members:** `camelCase` for members (e.g., `PaymentStatus.partiallyPaid`, `PaymentMethod.billToRoom`). **Strictly avoid snake_case** for enum members to comply with enterprise lint rules.
- **Constants:** `kPascalCase` or `SCREAMING_SNAKE_CASE` (e.g., `kDefaultPadding`)

### B. Widget Guidelines
- **Stateless Preferred:** Use `StatelessWidget` unless local state (like `TextEditingController`) is absolutely necessary.
- **Extract Widgets:** If a `build` method exceeds **100 lines**, extract parts into smaller widgets.
- **Const Constructors:** Always use `const` where possible.
- **Theming:** Access colors/styles via `Theme.of(context)` or `AppColors`. **Do not hardcode hex values.**

### C. State Management (Cubit)
- **Logic Isolation:** Business logic **NEVER** lives in the UI.
- **Pattern:** UI -> Cubit -> Repository -> Data Source.
- **State:** Use `Equatable` for States to ensure efficient rebuilds.

### D. Routing
- **Static Routes:** Every screen must have a `static const String routeName = '/...';`.
- **Navigation:** Use `Navigator.pushNamed` with the static constant.

---

## 6. Expert Refactoring Guidelines

When modifying code, apply these expert-level practices:

1.  **DRY (Don't Repeat Yourself):** If you see duplicated UI code, move it to `lib/component/` or a shared widget.
2.  **SOLID Principles:**
    *   **S:** Classes should have a single responsibility.
    *   **O:** Open for extension, closed for modification.
    *   **D:** Depend on abstractions (Repositories), not concretions.
3.  **Performance:**
    *   Use `const` widgets.
    *   Avoid rebuilding the entire screen; use `BlocBuilder` on specific sections.
    *   Cache expensive computations.
4.  **Error Handling:**
    *   Catch errors in the Repository layer.
    *   Return `Either<Failure, Success>` or throw custom Exceptions caught by the Cubit.
    *   Show user-friendly error messages (Snackbars/Dialogs) via `BlocListener`.

### E. Testing Standards (Established Jan 2026)
- **Unit Testing:** Mandatory for Cubits. Use `bloc_test` and `mocktail`.
- **Mocks:** Dependencies (Repositories/Services) must be mocked using `Mock` classes.
- **Async Control:** Use `StreamController` in tests to simulate real-time data flow (e.g., Firebase streams).
- **Validation:** Always verify that dependency methods were called using `verify(...).called(n)`.

---

## 7. AI Agent Instructions

- **Read First:** Always read this file before starting a task to understand where files belong.
- **Update:** If you add a new module or significantly change the architecture, **UPDATE THIS FILE**.
- **No Duplication:** Do not create `product_list.dart` if `inventory/stock/ui/stock_list.dart` already exists. Check the file tree first.
- **Style:** Follow the "Premium Design" aesthetic. Use shadows, rounded corners, and smooth animations.

### Table & KDS Intelligence (SARGON)
- **Table Entity**: Physical tables are first-class citizens with seating capacities and joinable logic.
- **Automated Lifecycle**: Tables transition automatically through states: `Available` -> `Occupied` -> `Billed` -> `Cleaning`. Transition to `Cleaning` auto-creates housekeeping checklists via Firebase; completion reverts status to `Available`.
- **Pax-Based Table Suggestion**: Algorithmically suggests the best table fit based on guest count to maximize floor yield.
- **Production KDS**: Item-level status tracking (Pending -> Fired -> Preparing -> Ready -> Served) with SLA enforcement.
- **Dynamic Offer Engine**: Real-time offer application from Order History with intelligent discount logic.

### Private Event Intelligence
- **Hall Multi-Selection**: Book multiple halls for a single event with aggregate capacity checks.
- **Proactive Conflict Detection**: Real-time checking of hall availability during event creation.
- **Live Quote Estimator**: Instant financial breakdown (Base + Per-Pax) during planning/draft phases.
- **Incident Tracking**: Integrated safety/operational logging with financial impact assessment.
- **Vendor PO Sync**: Real-time tracking of external vendor costs passed to event billing.

### Centralized Auditing System & Multi-Tenancy (Enterprise-Ready)
- **Backend-Enforced**: Audit fields (`createdOn`, `createdBy`, `updatedOn`, `updatedBy`) are managed by Cloud Functions triggers for maximum integrity.
- **BaseFirestoreRepository**: A generic repository pattern that automatically injects `_userId` for backend validation and supports soft deletes (`isDeleted`). It also provides `getBaseQuery(hotelId)` for tenant isolation.
- **BaseEntity**: All auditable and tenant-specific models **MUST** extend `BaseEntity` to ensure consistent lifecycle tracking and mandatory `hotelId` association.
- **Tenant Isolation**: 
    - Absolutely NO hardcoded `hotelId` literals (e.g., `'default'`, `'persona_hotel'`) allowed in production code.
    - Use `'unknown'` or `'persona_hotel'` ONLY as explicitly defined fallbacks in models or seeding logic.
    - Use `context.hotelId` (via `BuildContext` extension) in UI components.
    - Cubits must accept `hotelId` in their initialization or loading methods (e.g., `loadOrders(String hotelId)`).
    - Database services must propagate `hotelId` to all path-building methods.
- **Active Database**: **Cloud Firestore** is the active database. `database.rules.json` is legacy, unused Realtime Database (RTDB) rules.
- **Soft Deletes**: Standardized soft delete mechanism across all Firestore-backed entities.
- **Security Rules (`firestore.rules`)**: Industry-level role-scoped Firestore Security Rules featuring multi-tenant isolation, RBAC helpers (`isOwnerOrSuperAdmin()`, `isAdminOrManager()`, `sharesHotelWith()`), scoped `/users` and `/hotels/{hotelId}` subcollection rules (sensitive config, financial records, events/halls, immutable tenant `audit_logs`), and root `/audit_logs` requiring `hotelId`.
- **Tenant-Scoped Repositories**: `event_repository.dart` scopes event collections under `hotels/{hotelId}/...` matching `DatabaseEvents` and `firestore.rules`.
- **Atomic KDS Batch Actions**: `OrderCubit` exposes `batchUpdateItemKdsStatus()` and `fireCourses()` (single Firestore write + `_deriveOrderStatus`) used by `KdsTicket` batch actions.
- **Seed & Demo Build Flags**: `database_seed.dart` (`initializeDummyData`) is gated behind `kDebugMode || ENABLE_SEED`, and `LoginScreen` Quick Login chips are gated behind `kDebugMode || ENABLE_DEMO_LOGIN`.
- **Permanent Showcase Seeding**: `scripts/seed_firestore.js` and `scripts/cleanup_seed.js` (`--dry-run` default / `--execute` required) manage deterministic `isSeed: true` showcase data for Firestore.

---

## 8. 🚀 Quick Reference: Reusable Components & Flows

> **PURPOSE:** Before creating ANY new component, **CHECK THIS LIST** to see if it already exists and can be reused or extended.

### 🎨 Design System Components (`lib/component/`)

| Component | Path | Usage | Props |
| :--- | :--- | :--- | :--- |
| **PremiumButton** | `component/buttons/premium_button.dart` | Primary, Secondary, Outline, Danger buttons | `label`, `onPressed`, `isLoading`, `icon` |
| **AppCard** | `component/cards/app_card.dart` | Consistent card wrapper | `child`, `padding`, `elevation` |
| **AppTextField** | `component/inputs/app_text_field.dart` | Styled text input | `controller`, `label`, `hint`, `validator` |
| **AppDropdown** | `component/inputs/app_dropdown.dart` | Dropdown selector with optional FormBuilder support | `items`, `value`, `onChanged`, `name` (optional) |
| **AppPhoneField** | `component/inputs/app_phone_field.dart` | Standardized phone input with country picker | `controller`, `label`, `validator` |
| **CustomSnackbar** | Direct static call | Success, Error, Warning toasts | `CustomSnackbar.showSuccess(context, msg)` |

### 🔀 Reusable Dialogs & Modals

| Dialog | Path | When to Use | Key Props |
| :--- | :--- | :--- | :--- |
| **ApplyOfferDialog** | `features/orders/presentation/widgets/apply_offer_dialog.dart` | Select and apply offers to orders | `orderId`, `onApply(Offer)` |
| **CustomerDetailsDialog** | `features/billing/ui/widgets/customer_details_dialog.dart` | Capture customer for loyalty | `onConfirm(Customer?)` |
| **ConfirmationDialog** | `component/dialogs/confirmation_dialog.dart` | Yes/No prompts | `title`, `message`, `onConfirm` |

### 📄 Full-Page Screens Reference

| Screen | Route | Purpose | Key Features |
| :--- | :--- | :--- | :--- |
| **DashboardScreen** | `/dashboard` | Landing page with KPIs | Role-based metrics, real-time refresh |
| **TableDashboardScreen** | `/tables` | Visual table floor plan | Table status, capacity, join tables |
| **OrderTakingScreen** | `/order-taking` | Create new order | Menu grid, category filter, auto-merge for same table |
| **OrderHistoryScreen** | `/order-history` | View all orders | Real-time KDS status, Apply Offer, Generate Bill, Payment |
| **KitchenScreen** | `/kitchen` | Kitchen Display System | Course firing, SLA tracking, priority sorting |
| **BillingScreen** | `/billing` | Generate bill | Tax calculation, offer application, loyalty redemption |
| **RoomsScreen** | `/rooms` | Room bookings | Guest check-in, room service link |

### 🔁 Common Business Flows (MUST FOLLOW)

#### Flow 1: Dine-In Order to Payment
```
TableDashboardScreen → Select Table
  ↓
OrderTakingScreen → Add Menu Items → Save Order
  ↓
KitchenScreen → Fire Courses → Mark Ready → Serve
  ↓
OrderHistoryScreen → Apply Offer (Optional) → Generate Bill
  ↓
CustomerDetailsDialog → Link Customer for Loyalty (OR Skip)
  ↓
BillingCubit.createBill() → Tax Calculation with Discounts
  ↓
OrderHistoryScreen → Add Payment
  ↓
PaymentDialog → Select Method → Process
  ↓
Table Status → Cleaning → Auto-Create Checklist
```

#### Flow 2: Room Service Order
```
RoomsScreen → Select Room with Active Booking
  ↓
OrderTakingScreen → Add Items (roomId & bookingId auto-linked)
  ↓
[Same KDS flow as Dine-In]
  ↓
Generate Bill → Customer Details SKIPPED (fetch from Booking)
  ↓
BillingCubit.createBill(bookingId, customerId from booking)
  ↓
Payment → Bill to Room (adds to Folio)
```

#### Flow 3: Apply Offer to Order
```
OrderHistoryScreen → Select Order (status: Pending)
  ↓
Tap "Apply Offer" Button
  ↓
ApplyOfferDialog → Shows Active Offers
  ↓
Select Offer → OrderCubit.applyOfferToOrder(orderId, offer)
  ↓
OrderCubit Calculates Discount → Updates OrderItem.discountAmount
  ↓
Saves Order to Firebase
  ↓
UI Re-renders → Shows Discounted Price in Order Items
  ↓
Tax Summary (Est.) → Reflects Discount in Grand Total
```

### 🛠️ Core Services Reference

| Service | Path | Key Methods |
| :--- | :--- | :--- |
| **DatabaseService** | `core/services/database_service.dart` | `streamOrders()`, `saveOrder()`, `updateOrderStatus()` |
| **AuthService** | `core/services/auth_service.dart` | `signInWithPhone()`, `verifyOTP()` |
| **DiscountCalculator** | `features/billing/logic/discount_calculator.dart` | `calculateTaxSummary(orders, taxRule, scRule, manualDiscounts)` |
| **AuditService** | `core/services/audit_service.dart` | `log(userId, action, entity, metadata)` |

### 📊 Centralized Models (`lib/core/models/`)

**DO NOT create duplicate models. All domain models live here.**

| Model | File | Critical Fields |
| :--- | :--- | :--- |
| **Order** | `order_model.dart` | `id`, `tableId`, `roomId`, `bookingId`, `customerId`, `items[]`, `status`, `paymentStatus` |
| **OrderItem** | `order_model.dart` | `id`, `menuItemId`, `name`, `price`, `quantity`, `discountAmount`, `discountType`, `kdsStatus` |
| **Bill** | `bill_model.dart` | `id`, `orderIds[]`, `customerId`, `redeemedPoints`, `taxSummary`, `payments[]`, `grandTotal` |
| **BillTaxSummary** | `bill_model.dart` | `subTotal`, `cgstAmount`, `sgstAmount`, `serviceChargeAmount`, `totalDiscountAmount`, `grandTotal` |
| **Offer** | `offer_model.dart` | `id`, `name`, `offerType`, `discountType`, `discountValue`, `maxDiscountAmount`, `applicableItemIds[]` |
| **Customer** | `customer_model.dart` | `id`, `name`, `phone`, `email`, `loyaltyInfo` |
| **LoyaltyInfo** | `loyalty_model.dart` | `tierId`, `totalPoints`, `availablePoints`, `lifetimeSpend` |
| **Booking** | `booking_model.dart` | `id`, `roomId`, `guestName`, `phone`, `email`, `customerId` |

---

## 9. ⚠️ Common Issues & Solutions

| Problem | Root Cause | Solution |
| :--- | :--- | :--- |
| **Offer not applying** | `discountAmount` not persisted in OrderItem | Ensure `OrderCubit.applyOfferToOrder()` saves updated order with `item.discountAmount` |
| **Tax not reflecting discount** | `DiscountCalculator` not receiving updated order items | Pass order with `item.discountAmount` populated to `calculateTaxSummary()` |
| **Customer dialog shows for room orders** | Logic doesn't check `order.roomId != null` | In `OrderHistoryScreen`, skip dialog if `order.roomId` exists; fetch customer from booking |
| **Skip button doesn't close dialog** | `onConfirm(null)` doesn't dismiss dialog | Must call `Navigator.pop(context)` inside `onConfirm` callback |
| **Dashboard TypeError** | Firebase RTDB returns `LinkedMap` instead of `Map` | Use safe casting: `Map<dynamic, dynamic>.from(value)` in `_mapList()` |
| **Loyalty points not calculated** | `BillingCubit.createBill()` missing `customerId` | Ensure `customerId` is passed and loyalty logic runs post-bill |

---

## 10. Development Workflow Checklist

Before committing ANY feature:
- [ ] Checked this Quick Reference for existing components
- [ ] Verified no duplicate models in `lib/core/models/`
- [ ] Updated `firestore.rules` for new Firebase paths (`database.rules.json` is legacy unused RTDB rules)
- [ ] Added unit tests for new Cubits
- [ ] Ran `flutter analyze` with zero errors
- [ ] Tested on mobile and web
- [ ] Updated ARCHITECTURE.md if introducing new patterns

---

## 11. 🧠 Agent Skills Ecosystem (`.agents/skills/`)

The workspace is configured with auto-invocable agent skills located in `.agents/skills/`:
- **Superpowers (14 skills)**: `systematic-debugging`, `test-driven-development`, `writing-plans`, `executing-plans`, `verification-before-completion`, `subagent-driven-development`, `brainstorming`, `dispatching-parallel-agents`, `finishing-a-development-branch`, `requesting-code-review`, `receiving-code-review`, `using-git-worktrees`, `using-superpowers`, `writing-skills`.
- **Ponytail (6 skills)**: `ponytail`, `ponytail-review`, `ponytail-audit`, `ponytail-debt`, `ponytail-gain`, `ponytail-help` (Minimalist, zero-bloat senior dev engineering).
- **Prompt Master**: `prompt-master` (Targeted prompt engineering and token-efficient prompt synthesis).
- **MarkItDown**: `markitdown` (Document and multi-modal extraction/conversion to Markdown).
- **Graphify**: `graphify` (Knowledge graph AST codebase analysis and community navigation).

Skills are governed by `.agents/rules/auto_skills.md` and automatically invoked based on matching development context.

---

## 12. 📚 Module Knowledge Base & System Maps (`docs/modules/`)

For in-depth module-by-module documentation, multi-entrypoint workflows, and visual graphs:
- **Master Knowledge Index**: [docs/modules/INDEX.md](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/docs/modules/INDEX.md)
- **Firestore Database Schema Map**: [docs/DATABASE_SCHEMA_MAP.md](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/docs/DATABASE_SCHEMA_MAP.md)
- **Events Module Task Tracker**: [docs/EVENTS_TASK_TRACKER.md](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/docs/EVENTS_TASK_TRACKER.md)
- **Multi-Entrypoint Logic Linkage**: [docs/modules/LOGIC_LINKAGE_MATRIX.md](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/docs/modules/LOGIC_LINKAGE_MATRIX.md)
- **Codebase Issues Registry**: [docs/modules/ISSUES_AND_MISMATCHES.md](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/docs/modules/ISSUES_AND_MISMATCHES.md)
- **Operational Exceptions Spec (57 Scenarios)**: [docs/OPERATIONAL_EXCEPTIONS_SPEC.md](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/docs/OPERATIONAL_EXCEPTIONS_SPEC.md)
- **Interactive System Maps**: Located in `docs/diagrams/` (`order_lifecycle.html`, `room_service_lifecycle.html`, `event_booking_lifecycle.html`).
