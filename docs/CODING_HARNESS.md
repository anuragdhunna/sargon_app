# Sargon App — AI Coding & Verification Harness

> Minimal, token-efficient protocol for AI agents and developers working in `sargon_app`.
> Last updated: 2026-12-30

---

## 1. Pre-Read Protocol (Save Tokens First)

Before opening raw files or running broad searches:
1. **Open [`docs/QUICK_LINKS.md`](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/docs/QUICK_LINKS.md) first** for 1-lookup links to routes, feature screens/cubits, models, and `lib/component/`.
2. **Query the graph:** `graphify query "<concept>"` (or `graphify explain "<symbol>"` / `graphify path "<A>" "<B>"`). Only grep when verifying an exact literal or line number.
3. **Read `ARCHITECTURE.md` headers only** (`grep -n '^#' ARCHITECTURE.md`) and jump to the relevant section.
4. **Check `graphify-out/GRAPH_REPORT.md` top summary** (lines 1–100) for freshness commit and community hubs.
5. **Never scan 20 files to "get oriented."** Read only the exact files on the edit path plus their direct callers/tests.
6. **After code changes:** run `graphify update .` (AST-only, zero API cost) and regenerate `docs/QUICK_LINKS.md` when adding screens, cubits, models, or components.

---

## 2. Minimalist Code Rules (`ponytail`)

- **Smallest working diff.** Change only what the task requires; no speculative abstractions or drive-by refactors.
- **Reuse before creating:**
  - UI components → `lib/component/` and `lib/core/widgets/` (always use `AppPhoneField` for phone numbers).
  - Domain models → `lib/core/models/` (never duplicate entities inside features).
  - Business logic → Cubits → Repositories → Services (never inside widgets; never hardcode business rules).
- **File size ceiling:** keep files under 400–600 lines. When adding substantial UI to a file already >400 lines, extract a widget file.
- **Tenant & rule hygiene:**
  - Every tenant collection lives under `hotels/{hotelId}/...` (exceptions: root `users`, `hotels`, `audit_logs`, `_migrations`).
  - Update `firestore.rules` whenever adding a screen or collection.
  - Guard `BuildContext` after `await` (`mounted` / `context.mounted` or capture cubits before the async gap).
  - Keep `ARCHITECTURE.md` minimal; update it only when a new module/feature is added.

---

## 3. Token-Efficient Verification (Python Harness)

All harness scripts live in `scripts/harness/` (Python 3 stdlib only, zero installs):

| Script | Purpose |
| :--- | :--- |
| `python3 scripts/harness/preflight.py` | **One-command gate:** runs `audit_gaps.py --changed` + `verify.py` (supports `--test <path>`). |
| `python3 scripts/harness/verify.py` | Compact `flutter analyze --no-pub` (counts + error/warning lines) and `flutter test --no-pub -r compact` (optional `--test <path>`). Exits non-zero on error/failure. |
| `python3 scripts/harness/audit_gaps.py` | Fast static scanner (<1s): >400/500 lines, `null as dynamic`, empty `onPressed`, hardcoded `'default'`/`'persona_hotel'`, `BuildContext`-after-`await` heuristic, and untested Cubits/Models. Pass `--changed` for `git diff` only. |
| `python3 scripts/harness/quick_links.py` | Regenerates [`docs/QUICK_LINKS.md`](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/docs/QUICK_LINKS.md) with clickable `file://` links to routes, screens, cubits, models, and components. |

For single-feature iteration, target one file/dir first (`python3 scripts/harness/verify.py --test test/features/<module>/`), then run `python3 scripts/harness/preflight.py` once before finishing. (`./scripts/verify.sh` remains available as a shell wrapper.)

---

## 4. Session & Context Strategy

- **When to `/compact` (`strategic-compact`):**
  - After finishing an audit/discovery phase and before starting edits.
  - After completing a multi-file fix and verifying it green.
  - Whenever context grows past ~60% with large tool outputs you no longer need.
- **Parallel subagents vs single-file edits:**
  - **Single-file / tightly coupled bug fix:** do it directly in one turn (cheaper than spawning).
  - **2+ independent modules/files with zero overlap:** spawn parallel subagents with explicit exclusive file lists.
- **Reusable short prompt templates:**
  - **New screen:** `"Add <ScreenName> under lib/features/<mod>/presentation/screens/ using lib/component/, route in app_router.dart, RoleGuard + firestore.rules check, unit/widget test. Verify with ./scripts/verify.sh."`
  - **Bug fix:** `"Use systematic-debugging on <symptom> in <file:line>. Minimal fix, add regression test, run ./scripts/verify.sh."`
  - **Role/security audit:** `"Read-only audit of role <role> across firestore.rules, role_guard.dart, app_router.dart, and main_layout.dart. Report file:line + severity only."`
  - **Seed update:** `"Update lib/core/services/database/database_seed.dart and scripts/seed_firestore.js together with deterministic seed_* IDs + isSeed: true. Run node --check and --dry-run."`

---

## 5. Auto-Skill Mandate (Main + Sub-Agents)

Agents MUST automatically apply the matching skill **without waiting for the user to name it**:

| Task Type | Skill(s) to Invoke |
| :--- | :--- |
| Architecture / dependency / cross-module gaps | `graphify` |
| Simplest edit, PR review, removing bloat | `ponytail`, `ponytail-review`, `ponytail-audit` |
| Bug, runtime crash, failing test (root-cause first) | `systematic-debugging` |
| New Cubit, Repository, Model, or business logic | `test-driven-development` |
| Firestore security rules (`firestore.rules`) | `firestore-rules-author` |
| Multi-step feature or refactor | `writing-plans`, `executing-plans` |
| Independent parallel tasks | `dispatching-parallel-agents`, `subagent-driven-development` |
| Claiming work is done | `verification-before-completion` (`python3 scripts/harness/preflight.py`) |
| Reading PDF/DOCX/XLSX/CSV/HTML docs | `markitdown` |
| Architecture / flow diagrams | `archify` |
| Writing or refining prompts | `prompt-master` |
| UI/UX polish, Flutter design intelligence, typography, color, layout | `ui-ux-pro-max`, `design`, `design-system`, `ui-styling`, `brand`, `banner-design`, `slides` |
| Reference design systems / `DESIGN.md` tokens & visual inspiration (134 brands) | `awesome-design-md` (`.agents/skills/awesome-design-md/design-md/<brand>/DESIGN.md`) |
| Spec/design/review/debug/refactor engineering workflows | `code-review`, `codebase-design`, `diagnosing-bugs`, `domain-modeling`, `improve-codebase-architecture`, `implement`, `implement-spec`, `to-spec`, `to-tickets`, `triage`, `grill-me`, `grill-with-docs`, `tdd`, `pr`, `prototype`, `research`, `retro`, `wayfinder`, `wizard`, `handoff`, `writing-for-agents` |

---

## 5b. Pre-Feature Edge-Case Checklist (Permanent)

Invoked automatically via `using-superpowers` / `brainstorming` **BEFORE** coding any feature:

1. **Never auto-fill business dates** — keep date/time empty & mandatory via `AppDateTimePicker`.
2. **Guard time-sensitive actions** — block seating future-date reservations; block closing unstarted shifts.
3. **Confirmation dialogs** on irreversible/state-changing actions (Seat, Cancel, No-Show, Delete).
4. **Money math edge cases** — advances, overpayments, partial refunds, cancellation policy, × quantity discounts, `billToRoom` exclusion, cancelled-item billing exclusion.
5. **Anti-fraud & role isolation** — public QR feedback vs internal staff read-only inbox; never let staff submit fake ratings.
6. **Reuse UI & i18n** — always reuse `lib/component/` widgets (for theme-ability) + `AppStrings.langOf(context)` (`en`/`hi`/`pa`).
7. **FAB / bottom-bar overlap** — check `ScreenGuideButton` offset in `_mobileGuideBottomOffset` (`lib/core/ui/main_layout.dart`).
8. **Dietary filters on menus & ordering** — expose `Veg` / `Non-Veg` / `Egg` / `Vegan` filter chips wherever guests or staff browse/order food.
9. **Reason picker on cancellations/removals** — every cancellation/removal must offer 1-tap suggestion chips + custom reason (`ReasonPickerDialog`).
10. **Reservation `No-Show` time guard** — never allow `No-Show` before the scheduled reservation time.
11. **Waitlist table assignment** — waitlist `Seat` must explicitly assign an available table (best-fit suggested) and occupy it.
12. **Loss-making menu item guard** — block saving menu items where `cost > price` and provide a 1-tap Edit link from Food Costing.
13. **Numeric input UX** — use `hint: '0'` (never stuck `'0'` value), clear on focus, and never lose focus on rebuild.
14. **Draggable floating helpers** — floating helper buttons (`Guide`) must be user-draggable and clamped to viewport bounds.
15. **Scannable QR codes for guest links** — guest-facing self-service links (feedback, menus) must show a scannable **QR code**, not just raw URL text.

---

## 5c. Session Lessons Learned (Permanent Guardrails)

Every time a real bug class is fixed, add a fast check in `scripts/harness/audit_gaps.py` (or `scenario_check.py`) and log it here:

| Bug Class Caught | Guardrail / Invariant | Automated Check |
| :--- | :--- | :--- |
| **Menu recipes mandatory** | Enforce `recipe.isNotEmpty` on save in `menu_form_screen.dart` and warn in `StockManagerService` when skipping deduction. | `audit_gaps.py` (`menu_form_screen.dart` guard check) |
| **`billToRoom` double-counting** | Do not count room-folio-transferred bills as cash/card revenue twice in daily/sales summaries. | Revenue/billing unit tests |
| **Happy Hour × qty** | Always multiply Happy Hour per-unit discount by item `quantity` (never flat per-line). | Billing calculator tests |
| **Safari `theme-color` & Punjabi TTS fallback** | Keep `theme-color` + `viewport-fit=cover` in `web/index.html`, wrap UI in `SafeArea`, and handle async `speechSynthesis` with Punjabi → Hindi fallback. | `scenario_check.py` / manual Safari smoke |
| **`enabledFeatures` lockout** | Never gate core navigation or admin recovery screens behind unset/false `enabledFeatures` flags. | Role/feature-flag audit |
| **`owner` tenant mismatch** | Scope `owner` reads/writes strictly to `user.hotelId`; never default missing `hotelId` to `'persona_hotel'` or `'default'`. | `audit_gaps.py` (`hardcoded tenant`) + `firestore.rules` |
| **`Attendance` privacy** | Employees may only read/write their own attendance records; admins/managers scope to `hotelId`. | `firestore.rules` + auth tests |
| **`ScreenGuideButton` overlap & icon fallback** | Offset floating guide button dynamically above FABs/bottom cart bars (`SafeArea`); use `CustomPaint` speaker fallback when icon font fails. | Visual mobile check (`main_layout.dart`) |
| **`Created by null`** | Never interpolate nullable display names directly (e.g. `'Created by $x'`); fallback to `'Unknown'` / `'System'` and guard null. | `audit_gaps.py` (`'Created by $` check) |
| **`/mock/images/` & `Image.file(` on Web** | Never commit hardcoded `/mock/images/` paths or call `Image.file(` in cross-platform/web code. | `audit_gaps.py` (`Image.file(`, `/mock/images/`) |
| **Inline `Color _*StatusColor(...)` in screens** | Never place enum-to-color helpers inline in `*_screen.dart`; centralize them in `lib/theme/status_colors.dart`. | `audit_gaps.py` (inline status-color check) |
| **Strict 400-line max per file** | Every edited/new Dart file must stay **≤ 400 lines**; split widgets/dialogs/helpers into sub-files instead of growing existing screens. | `audit_gaps.py` (`>400 lines` violation report) |

---

## 6. Remaining High-Value Gaps (Post-Fix Audit, 2026-12-30)

Fixed in the previous swarm wave (`#14`–`#17`): Firestore RBAC/self-elevation lockdown, `RoleGuard` missing routes & `maintenance`/`security`/`staff` logout loop, public `/customer/*` routes, `SuperAdminDashboard` route, KDS atomic batch updates & stock deduction parity, `OrderHistory` / `Billing` / `PaymentDialog` / `RoomFolio` crash & workflow fixes, `EventRepository` tenant subcollection alignment, and idempotent `seed_*` Firestore + Node seed/cleanup scripts.

| Priority | Area | Gap | Source |
| :--- | :--- | :--- | :--- |
| **P0** | Firebase Config | `lib/firebase_options.dart` still has `mock-api-key` / `mock-project-id` placeholders; verify real project config (`sargon-25f65`) before prod builds or live scripts. | `#7` |
| **P0** | Firestore Rules / Functions | `functions/src/index.ts` audit triggers bind to top-level `{collection}/{docId}` instead of `hotels/{hotelId}/{sub}/{docId}`. Remove unused legacy `database.rules.json` reference in `firebase.json`. | `#6`, `#7` |
| **P0** | Auth Hardening | `DatabaseUsers.saveUser/updateUserStatus/deleteUser` ignore `hotelId` param; `User.fromJson` silently defaults missing `hotelId` to `'persona_hotel'`; `AuthCubit` fallback mocks synthesize `test_hotel_*`. | `#6` |
| **P1** | Attendance & Performance | `AttendanceRepository` still uses in-memory `_mockHistory` + hardcoded Delhi coords; not wired to `hotels/{hotelId}/attendance`. `PerformanceRepository` inherits that mock. | `#7` |
| **P1** | Test Coverage | 0/28 models have JSON unit tests; 15/25 Cubits untested; 7/12 repos untested (`EventRepository`, `Billing`/`Order` gaps, `AttendanceRepository`, `InventoryRepository`, `Loyalty`/`Offer`). `test/widget_test.dart` is empty. | `#8` |
| **P1** | Static Analysis Cleanup | 173 `flutter analyze` infos (down from 180 pre-fix; mostly `deprecated_member_use`, `avoid_print`, and remaining `use_build_context_synchronously` sites). | `#8` + `verify.sh` |
| **P2** | Payments & Folio UX | `PaymentDialog` lacks split payments & quick-amount chips; `RoomFolioScreen` shows hardcoded `'₹0'` for Misc/Other charges and `settleFolio` skips loyalty point awards. | `#9` |
| **P2** | Customer QR Parity | Block ordering/notes/promo UX polish & verify `customer_order_cubit_test.dart` stubs for `getTables`/`getOrders`. | `#9`, `#16` |
| **P2** | Notifications & Alerts | No live alert badge/banner surfaced on KDS/Table screens during peak service (`notification_screen.dart` is pull-to-refresh only). | `#9` |
| **P2** | Oversized Files (>500 lines) | 12 files exceed 500 lines (top: `event_models.dart` 695, `database_seed.dart` 614, `offer_management_screen.dart` 597, `billing_screen.dart` 597, `table_dashboard_screen.dart` 590, `create_booking_dialog.dart` 589, `rooms_screen.dart` 582). Split only when touching them. | `#8` |

---

## 7. Go-Live Readiness Checklist

- [ ] Replace placeholder keys in `lib/firebase_options.dart` with real production Firebase config.
- [ ] Deploy updated `firestore.rules` and remove unused `database.rules.json` entry from `firebase.json`.
- [ ] Build release with `ENABLE_SEED=false` and `ENABLE_DEMO_LOGIN=false` (default in release mode).
- [ ] Run `node scripts/cleanup_seed.js --hotel=persona_hotel --dry-run`, verify list, then `--execute` (or isolate `persona_hotel` as sandbox and onboard real hotels with new `hotelId`s).
- [ ] Delete demo `@sargon.com` Firebase Auth accounts if not needed in production.
- [ ] Fix remaining `use_build_context_synchronously` infos and verify `./scripts/verify.sh` exits `0`.
- [ ] Add smoke tests for critical flows (auth login, order → KDS → bill → payment, folio settlement, QR ordering).
