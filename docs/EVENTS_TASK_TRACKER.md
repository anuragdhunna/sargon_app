# Events Module — Cross-Agent Task Tracker & Handoff Guide

> **Purpose:** Portable source of truth so ANY AI agent (Antigravity, Cursor, Claude Code, etc.) can resume **Events** work in 30 seconds without re-scanning the codebase.  
> **Last Updated:** 2026-12-30  
> **Audit Reference:** Swarm board `#66` (`events-auditor`) · Implementation phases `#68`–`#70`

---

## 1. Business Domain Context (Indian Society & Hospitality)

The Events module manages private banquets, society gatherings, and hotel functions end-to-end:

- **Event Types (quick-select + manual "Other / Custom"):** Kitty Party, Corporate Conference, Birthday, Engagement, Wedding / Sangeet, Anniversary, Reception, Pooja / Havan, Farewell, or custom free-text.
- **Venue / Hall(s):** Multi-hall selection from `halls` collection (aggregate capacity checks + conflict detection) plus optional `customVenueName` fallback for unlisted lawns, rooftops, or terraces.
- **Guest Count (Pax):** Quick-select presets (`25`, `50`, `100`, `150`, `250`, `500`) + manual entry.
- **Food Source:** `inHouse` (hotel catering), `outside` (outside caterer), `mixed` (both), `none` (venue-only) + optional `foodNotes` (e.g., Jain / Veg / Non-Veg / outside caterer name). `MenuSelector` is only shown for `inHouse` or `mixed`.
- **Seating Layout:** Round Tables, Theatre, U-Shape, Classroom, Buffet / Standing, or custom free-text.
- **Customizations & Add-ons:**
  - Structured `HallFeature` selections (`featureId`, `arrangement`: `'customer' | 'management'`).
  - Quick-select preset chips + custom add-on entry (`Decorations`, `DJ & Sound`, `Lighting`, `Stage`, `Projector & Mic`, `Photography`, `AC / Power Backup`, `Valet / Parking`, plus free-text `customAddOns`).
- **Pricing, Tax, Advance & Billing:** `PricingCategory` (`perPax`, `package`, `itemized`, `hybrid`), `basePrice + (perPaxRate * pax) + addOns`, tax rules (`event_taxes` with fallback to `taxRules`), advance payment, and balance settlement.
- **Operations:** External vendor POs (`event_pos`), staff assignments (`event_staff`), and operational/safety incidents (`event_incidents`).

---

## 2. Architecture & Exact File Map

### Core Models & Data Layer
| Layer | File | Responsibility |
| :--- | :--- | :--- |
| **Models** | `lib/core/models/event_models.dart` | `Hall`, `HallFeature`, `EventFeatureSelection`, `EventStatus`, `PricingCategory`, `EventPricing`, `EventAddOn`, `PrivateEvent` (+ `VendorPO`, `EventStaff`, `EventIncident`) |
| **DB Service** | `lib/core/services/database/database_events.dart` | Firestore CRUD/streams under `hotels/{hotelId}/...` |
| **Seed Data** | `lib/core/services/database/database_seed.dart` | Seeded `events`, `halls`, `hall_features`, `event_taxes` (`seed_*` IDs, `isSeed: true`) |
| **Repository** | `lib/features/events/data/repositories/event_repository.dart` | Tenant-scoped repository wrapping `DatabaseEvents` & tax rule fallback |

### State Management
| File | Responsibility |
| :--- | :--- |
| `lib/features/events/logic/event_cubit.dart` | Streams (`events`, `halls`, `hallFeatures`, `eventTaxes`, `pos`, `staff`, `incidents`), conflict checks, `saveEvent(..., forceSave)`, status updates |
| `lib/features/events/logic/event_state.dart` | `Equatable` state + `EventStatusType` (`initial`, `loading`, `loaded`, `error`) |

### Screens & Widgets (`lib/features/events/presentation/`)
| File | Notes |
| :--- | :--- |
| `screens/event_list_screen.dart` | List, error + retry state, search & status chips, quick links (Calendar, Hall Mgmt, Reports) |
| `screens/event_creation_screen.dart` | Create / edit form, hall conflict override (`forceSave: true`), conditional `MenuSelector` |
| `screens/event_creation_screen_methods.dart` | Helper methods extracted from `event_creation_screen.dart` |
| `screens/event_details_screen.dart` | Full summary, date/time, eventType/foodSource/seating/addOns, human-readable `hallFeatures`, staff/PO/incident tabs |
| `screens/event_billing_screen.dart` | Subtotal via `computeSubtotal(expectedPax)`, tax rule dropdown matched by `id`, advance payment controller |
| `screens/event_calendar_screen.dart` | `TableCalendar` view with hall dots |
| `screens/event_reporting_screen.dart` | Real KPIs computed from `state.events` (upcoming, pax, revenue, event types) |
| `screens/hall_management_screen.dart` | CRUD for `halls` and `hall_features` |
| `widgets/event_quick_selectors.dart` | Reusable Indian-hospitality selectors (`EventTypeSelector`, `QuickPaxChips`, `FoodSourceSelector`, `SeatingLayoutSelector`, `EventAddOnsSelector`) |
| `widgets/event_form_widgets.dart` | `HallSelector`, `MenuSelector`, and shared creation form widgets |
| `widgets/event_pricing_widget.dart` | Pricing card & breakdown using `computeSubtotal(expectedPax)` |
| `widgets/event_vendor_po_widget.dart` | Vendor PO list & creation |
| `widgets/event_staff_assignment_widget.dart` | Staff assignment list & creation |
| `widgets/event_incident_widget.dart` | Incident logging & list |

### Routing, RBAC & Firestore
- **Routes (`lib/core/navigation/app_router.dart:311-351,376`):**
  - `/events` → `EventListScreen`
  - `/events/create` → `EventCreationScreen` (`state.extra as PrivateEvent?`)
  - `/events/details` → `EventDetailsScreen` (`state.extra as PrivateEvent`, redirects to `/events` if null)
  - `/events/billing` → `EventBillingScreen` (`state.extra as PrivateEvent`, redirects to `/events` if null)
  - `/events/reports` → `EventReportingScreen`
  - `/events/calendar` → `EventCalendarScreen`
  - `/settings/halls` → `HallManagementScreen`
- **RBAC (`lib/core/auth/role_guard.dart:76-78`):** `/events` and `/events/*` allow `UserRole.manager` and `UserRole.frontDesk`. `/settings/halls` requires `UserRole.manager`.
- **Firestore Collections & Rules (`firestore.rules:136-193`):**
  - `hotels/{hotelId}/events` — read: tenant; create/update: `superAdmin, owner, manager, frontDesk`; delete: admin/manager
  - `hotels/{hotelId}/halls`, `hall_features`, `event_staff` — read: tenant; write: admin/manager
  - `hotels/{hotelId}/event_taxes`, `event_tax_rules` — read: tenant; write: owner/superAdmin
  - `hotels/{hotelId}/event_bills` — read: tenant; create/update: `superAdmin, owner, manager, frontDesk`; delete: owner/superAdmin
  - `hotels/{hotelId}/event_pos` — read: tenant; create/update: admin/manager; delete: owner/superAdmin
  - `hotels/{hotelId}/event_incidents` — read/create/update: tenant; delete: admin/manager

---

## 3. Model Schema Reference (`lib/core/models/event_models.dart`)

### `EventPricing.computeSubtotal(int pax)`
Computes the event subtotal consistently across Billing, Pricing Card, and Reports:
- Replaces manual `basePrice`-only math that previously billed `perPax` events (e.g., `seed_evt_1`, `seed_evt_3`) as `₹0.00`.
- `perPaxRate` is included in `EventPricing.props`.

### New Backward-Compatible Fields on `PrivateEvent`
All fields default safely in `fromJson` so older Firestore docs continue parsing without migration:

| Field | Dart Type | Default | Allowed / Example Values |
| :--- | :--- | :--- | :--- |
| `eventType` | `String?` | `null` | `'Kitty Party'`, `'Corporate Conference'`, `'Birthday'`, `'Engagement'`, `'Wedding / Sangeet'`, `'Anniversary'`, `'Reception'`, `'Pooja / Havan'`, `'Farewell'`, or custom |
| `foodSource` | `String?` | `null` | `'inHouse'`, `'outside'`, `'mixed'`, `'none'` |
| `foodNotes` | `String?` | `null` | Dietary/caterer details (e.g., `'Pure Veg + Jain counter'`, caterer name) |
| `customVenueName` | `String?` | `null` | Fallback venue name when unlisted in `halls` |
| `seatingLayout` | `String?` | `null` | `'Round Tables'`, `'Theatre'`, `'U-Shape'`, `'Classroom'`, `'Buffet / Standing'`, or custom |
| `customAddOns` | `List<String>` | `const []` | Preset or free-text add-on labels (e.g., `['Decorations', 'DJ & Sound', 'Stage']`) |

---

## 4. Audit Root Causes & Implementation Status

| # | Root Cause (from `#66`) | Location | Phase | Status |
| :--- | :--- | :--- | :--- | :--- |
| 1 | Errors silently rendered as `"No events scheduled"` | `event_list_screen.dart:38-63` | E3 | In Progress (`events-list-details-ux`) |
| 2 | Un-cancelled Firestore streams & missing `streamHallFeatures()` loads | `event_cubit.dart`, `event_creation_screen.dart`, `event_details_screen.dart` | E1 / E2 / E3 | In Progress |
| 3 | Mutable `_lastHotelId` in `EventRepository` | `event_repository.dart:6,81,134,144,179,197,210` | Backlog | Open |
| 4 | Tax rule mismatch (`event_taxes` vs `taxRules`) | `event_repository.dart:166,175`, `database_events.dart:13` | E1 | In Progress (`events-model-logic`) — fallback to `taxRules` |
| 5 | Broken `perPaxRate` math (billed ₹0.00) & missing `perPaxRate` in `EventPricing.props` | `event_models.dart:194-200`, `event_billing_screen.dart:245-258`, `event_pricing_widget.dart:16-22`, `event_reporting_screen.dart:26-31` | E1 | In Progress (`events-model-logic`) |
| 6 | Conflict dialog "Proceed" silently blocked by `saveEvent` + fire-and-forget `context.pop()` | `event_creation_screen.dart:460-515`, `event_cubit.dart:99-115` | E1 / E2 | In Progress (`forceSave: true`) |
| 7 | `event.name` & `_buildInfoRow` overflow; missing `event.date` on Details | `event_list_screen.dart:111-118`, `event_details_screen.dart:143-147,216-225` | E3 | In Progress (`events-list-details-ux`) |
| 8 | `DropdownButtonFormField<TaxRule>` instance mismatch & uninitialized advance input | `event_billing_screen.dart:177,211-220` | E1 | In Progress (`events-model-logic`) |
| 9 | `updateEventStatus` writes `'updatedAt'` instead of `'updatedOn'` | `database_events.dart:118` | E1 | In Progress (`events-model-logic`) |
| 10 | Mock KPIs (`'5'` Upcoming, `'65%'` Profit, `'Chart Placeholder'`) | `event_reporting_screen.dart:65-72,114` | E1 | In Progress (`events-model-logic`) |
| 11 | Missing Indian hospitality quick-select UX (`eventType`, pax, `foodSource`, `seatingLayout`, `customAddOns`, `customVenueName`) | `event_quick_selectors.dart`, `event_creation_screen.dart` | E2 | In Progress (`events-creation-ux`) |
| 12 | `hall_management_screen.dart` `nextId` missing `hotelId` | `hall_management_screen.dart:363,456` | E3 | In Progress (`events-list-details-ux`) |

> **Verification note:** Update statuses from `In Progress` to `Fixed` after each agent posts `[done]` and `dart analyze` + targeted tests pass.

---

## 5. Future Backlog (Out of Scope for Phases E1–E3)

- [ ] **Persistent `event_bills` document:** Save settled invoices to `hotels/{hotelId}/event_bills` (rules already exist at `firestore.rules:166`).
- [ ] **Vendor PO edit & delete UI:** Allow editing/deleting POs directly in `event_vendor_po_widget.dart`.
- [ ] **Incident resolve toggle:** Add resolve/reopen status toggle in `event_incident_widget.dart`.
- [ ] **Deep-link / web-refresh by ID:** Change `/events/details` and `/events/billing` to accept `:eventId` path param so browser refresh doesn't drop `state.extra` (`app_router.dart:325,334`).
- [ ] **Eliminate `_lastHotelId`:** Pass explicit `hotelId` into all `EventRepository` methods (`event_repository.dart:6,81,134,144,179,197,210`).
- [ ] **Remove hardcoded `_defaultTaxRules` fallback:** Rely purely on Firestore `event_taxes` / `taxRules` (`event_billing_screen.dart:83-98`).
- [ ] **Calendar error & status filtering:** Add `EventStatusType.error` handling and status filter chips to `event_calendar_screen.dart`.
- [ ] **Unit tests:** Add `bloc_test` + `mocktail` coverage for `EventCubit` (`saveEvent(forceSave:)`, stream cancellation) and `EventPricing.computeSubtotal`.

---

## 6. Copy-Paste New AI Agent Onboarding Prompt

```text
You are working on the Events module of sargon_app (/Users/anuragdhunna/Downloads/Workspaces/sargon_app).
Read ARCHITECTURE.md and docs/EVENTS_TASK_TRACKER.md first — do NOT re-scan the whole repo.
Key facts: Flutter + Cubit + Cloud Firestore under hotels/{hotelId}/... (see firestore.rules:136-193).
Reuse lib/component/ widgets (especially AppPhoneField for all phone inputs) and keep files < 400-600 lines.
Check Section 4 (Status Table) and Section 5 (Future Backlog) in docs/EVENTS_TASK_TRACKER.md to see what is done vs open.
After edits: run `dart analyze` on modified files, update docs/EVENTS_TASK_TRACKER.md status, and update CHANGELOG.md if notable.
```
