# Sargon App — Root TODO

Compact status & handoff ledger designed to survive `/compact` and AI tool switches.

## Quick Context

- **Firebase Project:** `sargon-25f65` | **Live URL:** `https://sargon-25f65.web.app`
- **Seeded Hotels (186 docs each):** `persona_hotel`, `SZcNtK5MO6O0P9gkJHeK`, `5JLXaZUlICpUYoB9qpG7`
- **Harness Checks:** `python3 scripts/harness/preflight.py` · `python3 scripts/harness/scenario_check.py --strict` · `python3 scripts/harness/quick_links.py`
- **Key Docs:** [`ARCHITECTURE.md`](ARCHITECTURE.md) · [`docs/QUICK_LINKS.md`](docs/QUICK_LINKS.md) · [`docs/CODING_HARNESS.md`](docs/CODING_HARNESS.md) · [`docs/EVENTS_TASK_TRACKER.md`](docs/EVENTS_TASK_TRACKER.md) · [`docs/OPERATIONAL_EXCEPTIONS_SPEC.md`](docs/OPERATIONAL_EXCEPTIONS_SPEC.md)
- **Rules Reminder:** Always read `ARCHITECTURE.md` first; keep Firebase rules updated per screen; reuse `lib/component/` widgets and `app_phone_field.dart`; avoid hardcoding business rules; keep files under 400–600 lines.

## Completed (`[x]`)

### Security, Roles & RBAC
- [x] Role/RBAC audit & security hardening (Firestore rules, locked RTDB)
- [x] Tenant isolation checks across hotel-scoped collections
- [x] QR ordering caps & rate/abuse guardrails
- [x] Attendance privacy rules & restricted field/user access

### Waiter-First UX (Phase 1 & 2)
- [x] `/tables` default landing flow with 4 focused tabs
- [x] `READY` status badges for kitchen-completed items
- [x] 1-tap menu steppers for fast table order entry
- [x] `Mark Served` action & split-payment checkout support

### Module 1: Settings, Halls, Events & Audit
- [x] Settings base structure & hotel configuration
- [x] Configurable Halls (categories, capacity, equipment)
- [x] Indian-society Events workflow overhaul
- [x] Audit Logs read/query/rendering fix

### Module 2: Rooms & Front Desk Folio
- [x] Fixed `billToRoom` posting flow
- [x] Idempotent folio charge attachment (prevents duplicates)
- [x] Room tariff auto-reflected in folio
- [x] Room Service action button & checkout settlement gate

### Module 3: Inventory, PO & GRN
- [x] Atomic stock/receiving updates via `runTransaction`
- [x] GRN camera capture flow
- [x] Quality-control (QC) gating before stock acceptance
- [x] Unpaid completed POs tracking & settlement flow

### Module 4: CRM, Offers, Loyalty & HR
- [x] CRM updates & Firestore-backed syncing
- [x] Offers mobile redesign & Happy Hour × quantity discount math
- [x] Loyalty accrual/redemption integration
- [x] HR / Attendance Firestore sync

### Operational Exceptions
- [x] Shipped 12+ scenarios: `#1`, `#3`, `#6`, `#7`, `#12`, `#14`, `#20`, `#28`, `#30`, `#35`, `#40`, `#41`
- [x] Safe item removal flow with mandatory reason chips

### Menu Recipes & Live Media
- [x] Mandatory menu-item recipe mapping
- [x] 36 verified HTTP-200 Unsplash photos seeded across all 3 live hotels (`186` docs each)

### Mobile / Safari Polish & Localization
- [x] Web `theme-color` & `viewport-fit=cover` safe-area support
- [x] Selected tab pill highlight & explicit Logout button
- [x] `CustomPaint` speaker icon for audio/guide controls
- [x] Hindi / Punjabi / English guide support with English fallback

### Self-Improving Harness
- [x] Harness scripts in `scripts/harness/` (`preflight.py`, `scenario_check.py`, `quick_links.py`, `verify.py`, `audit_gaps.py`)
- [x] Harness rules & docs: `.agents/rules/token_harness.md` and `docs/CODING_HARNESS.md`
- [x] Pre-Feature Edge-Case Checklist added to `docs/CODING_HARNESS.md` & `.agents/rules/token_harness.md`

### Go-Live Polish Fixes (2026-12-31)
- [x] `AppDateTimePicker` mandatory empty date/time on reservations (no auto-fill)
- [x] Table reserved status sync & future-date seat guard
- [x] Advance / partial refund edge-case handling
- [x] Food Costing dish search + Menu Form live costing
- [x] 2-step Shift Start / Close reconciliation flow
- [x] QR-only anti-fraud Guest Feedback (public submit vs staff read-only inbox)
- [x] Mobile `ScreenGuideButton` FAB offset (`88.0`) for `/reservations`, `/food-costing`, `/shift-closing`, `/feedback`
- [x] `AppStrings` `en` / `hi` / `pa` keys for Go-Live screens

### UX Polish Batch & Harness Invariants (2026-12-31)
- [x] Draggable `ScreenGuideButton` in `lib/core/ui/main_layout.dart` clamped to viewport bounds (`_guideOffset` + `LayoutBuilder`)
- [x] Added permanent UX/Product Edge-Case invariants to `.agents/rules/token_harness.md` and `docs/CODING_HARNESS.md` (dietary filters, `ReasonPickerDialog` chips, `No-Show` time guard, waitlist best-fit table assignment, loss-making menu item block + Food Costing edit link, numeric input `hint: '0'` focus hygiene, draggable `Guide` button, scannable QR codes for guest links)

### Go-Live Polish & Cleanup (2027-01-01)
- [x] Unified `terracottaLinen` palette (removed purple `#4F46E5` clash) & compact room tiles
- [x] Eliminated duplicate Name/Phone inputs when existing customer selected in `CreateBookingDialog`
- [x] Pre-populated Customer dropdowns in Reservations & Waitlist
- [x] Updated `rooms_screen_test.dart` for full room category pill labels (94/94 tests green)
- [x] Removed inline `_getStatusColor()` wrapper in `table_dashboard_screen.dart` (calls `tableStatusColor(table.status)` directly)
- [x] Deployed live web build to `https://sargon-25f65.web.app`

## Pending (`[ ]`) — Go-Live vs Post-Launch Plan

### Next Ops Gate (Before Real Hotel Launch)
- [ ] Commit & push accumulated workspace changes to `origin/main`
- [ ] Deploy Cloud Functions: `firebase deploy --only functions --project sargon-25f65`
- [ ] Build production web bundle **without** demo flags (`ENABLE_DEMO_LOGIN` / `ENABLE_SEED`)
- [ ] Run `cleanup_seed.js --execute` before onboarding real hotel data
- [ ] Replace `mock-*` iOS/macOS placeholders in `lib/firebase_options.dart` (if shipping Apple apps)
- [x] **Table Reservations & Waitlist (P0)** — book tables by date/time/pax, walk-in waitlist with ETA, overlap check, smart table fit
- [x] **Food Costing & Menu Engineering (P0/P1)** — auto-compute dish ingredient cost, gross profit, and food-cost % from mandatory `MenuItem.recipe` + `Inventory` unit cost (plus Stars/Plowhorses/Puzzles/Dogs)
- [x] **Shift Closing & Daily Cash Reconciliation (P0/P1)** — opening cash + cash sales − refunds − expenses = expected drawer vs counted cash (shortage/overage reason + manager sign-off)
- [x] **QR Guest Feedback & Low-Rating Alert (P1, lightweight)** — post-bill/post-checkout 1–5 star rating + comment; rating < 3 alerts manager

### Post-Launch Roadmap (From Product Gap Analysis)
- [ ] **P1 — Unified CRM & Segmentation** (merge hotel guest + restaurant + banquet identity, birthday/anniversary, inactive comeback alerts)
- [ ] **P1 — Delivery Aggregator Layer** (order source enum: Dine-in/QR/Takeaway/Phone/WhatsApp/Swiggy/Zomato + shared stock guard)
- [ ] **P1 — Extended Hotel PMS** (room calendar, seasonal/weekend rates, out-of-order blocking, ADR/RevPAR/Occupancy metrics)
- [ ] **P1 — Procurement, HR/Payroll & Compliance** (vendor quotes/PO approvals, tip & service-charge distribution, GST/FSSAI expiry tracking)
- [ ] **P1 — Multi-Property Hierarchy** (Org → Property → Outlet, cross-property BI dashboard)
- [ ] **P2 — Differentiators** (AI demand forecasting, voice order taking, live ops control tower, self-service guest portal, Tally/Zoho Books, WhatsApp Business API)
- [ ] **Engineering Hygiene** (add `imageUrl` to `Hall` & `Room`, roll `AppStrings` to remaining screens, split >500-line files, expand Cubit/Widget tests, remaining P1 scenarios in `docs/OPERATIONAL_EXCEPTIONS_SPEC.md`)

### Product Decisions Needed Before Building
1. **Primary customer:** Standalone restaurants/cafes | Hotels w/ restaurants | Banquet venues | Modular (all)
2. **Deployment:** Cloud SaaS | Hybrid (offline-first + sync) | On-premise
3. **Positioning:** Affordable POS | Complete hospitality ERP | Premium hotel platform

---

*Last updated: 2027-01-01 (Go-Live Polish & Cleanup batch synced).*
