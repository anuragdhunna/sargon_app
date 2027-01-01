# Token-Efficient Coding Harness Rules

Follow `docs/CODING_HARNESS.md` on every task:

1. **Pre-read cheaply:** Check [`docs/QUICK_LINKS.md`](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/docs/QUICK_LINKS.md) for 1-lookup links, then query `graphify query "<topic>"` + `ARCHITECTURE.md` headers (`grep -n '^#' ARCHITECTURE.md`). Never scan 20 files to get oriented.
2. **Minimal diffs (`ponytail`):** Touch only what the task needs. Reuse `lib/component/`, `lib/core/widgets/`, `lib/core/models/`, and `AppPhoneField`. No business logic in widgets.
3. **Strict file size & helper separation (ALL new edits):**
   - **Max 400 lines per file:** No Dart file may exceed **400 lines**. If an edit pushes a file over 400 lines, split widgets/dialogs/helpers into sub-files (`widgets/`, `logic/`, or `lib/theme/`) in the same edit.
   - **No inline status/theme helper functions in screen files:** Centralize enum-to-color/style mappers (e.g., `tableStatusColor`, `orderStatusColor`, `kdsStatusColor`) in `lib/theme/status_colors.dart` (never inline `Color _xxxStatusColor(...)` inside `*_screen.dart`).
   - Use `hotels/{hotelId}/...` for tenant collections, update `firestore.rules` for new screens/collections, and guard `BuildContext` after `await`.
4. **Compact verification:** Use the Python harness (`scripts/harness/`, stdlib only) instead of dumping raw Flutter logs:
   - `python3 scripts/harness/preflight.py` (one-command gate: `audit_gaps.py --changed` + `verify.py`)
   - `python3 scripts/harness/verify.py [--test <path>]` (compact analyze + test)
   - `python3 scripts/harness/audit_gaps.py [--changed]` (fast <1s static gap scan)
   - `python3 scripts/harness/quick_links.py` (regenerate `docs/QUICK_LINKS.md` after adding routes/screens/cubits/models/components)
5. **Auto-Skill Routing (no prompt needed):** Main agents AND sub-agents MUST automatically apply: `graphify` (architecture/cross-module gaps), `ponytail` (minimal zero-bloat edits), `systematic-debugging` (root-cause before patching), `test-driven-development` (tests for business logic), `verification-before-completion` (`preflight.py` before claiming done), and `firestore-rules-author` (for `firestore.rules`).
   - **UI/UX & Design Systems:** Apply `ui-ux-pro-max` (has Flutter stack data), `design`, `design-system`, `ui-styling`, `brand`, `banner-design`, `slides` for UI/UX polish; use `awesome-design-md` (`design-md/<brand>/DESIGN.md`, 134 references) when picking visual language/tokens to map into `lib/theme/` and `lib/component/`.
   - **Engineering Workflows:** Apply `code-review`, `codebase-design`, `diagnosing-bugs`, `domain-modeling`, `improve-codebase-architecture`, `to-spec`, `to-tickets`, `implement-spec`, `implement`, `triage`, `grill-me`, `grill-with-docs`, `tdd`, `pr`, `prototype`, `research`, `retro`, `wayfinder`, `wizard`, `handoff`, and `writing-for-agents` when relevant.
6. **Pre-Feature Edge-Case Checklist (via `using-superpowers` / `brainstorming` BEFORE coding):**
   1. Never auto-fill business dates (keep date/time empty & mandatory via `AppDateTimePicker`).
   2. Guard time-sensitive actions (block seating future-date reservations; block closing unstarted shifts).
   3. Confirmation dialogs on irreversible/state-changing actions (Seat, Cancel, No-Show, Delete).
   4. Money math edge cases: advances, overpayments, partial refunds, cancellation policy, × quantity discounts, `billToRoom` exclusion, cancelled-item billing exclusion.
   5. Anti-fraud & role isolation (public QR feedback vs internal staff read-only inbox; never let staff submit fake ratings).
   6. Always reuse `lib/component/` widgets (for theme-ability) + `AppStrings.langOf(context)` (`en`/`hi`/`pa`).
   7. Check FAB / bottom-bar overlap with `ScreenGuideButton` (`_mobileGuideBottomOffset`).
7. **UI & Web Safety Invariants:**
   - Never overlap floating widgets (`ScreenGuideButton`) with FABs or bottom cart bars; offset dynamically per route inside `SafeArea`, and make floating helper buttons (`Guide`) user-draggable and clamped to viewport bounds.
   - Always handle iOS Safari `theme-color`, `viewport-fit=cover`, `SafeArea`, and async `speechSynthesis` fallbacks (e.g., Punjabi → Hindi).
   - Always guard `recipe.isNotEmpty` for menu items, never render literal `'null'`, never use `Image.file(` on Flutter Web, and never leave `/mock/images/`.
   - **UX / Product Edge-Case Invariants:**
     - Menus & ordering must expose dietary filters (`Veg` / `Non-Veg` / `Egg` / `Vegan`).
     - Every cancellation/removal must offer 1-tap suggestion chips + custom reason (`ReasonPickerDialog`).
     - Never allow `No-Show` before the scheduled reservation time.
     - Waitlist `Seat` must explicitly assign an available table (best-fit suggested) and occupy it.
     - Block saving loss-making menu items (`cost > price`) + provide 1-tap Edit link from Food Costing.
     - Numeric inputs use `hint: '0'` (never stuck `'0'` value), clear on focus, and never lose focus on rebuild.
     - Guest-facing self-service links (feedback, menus) must show a scannable **QR code** (not just raw URL text).
8. **Self-Improvement Loop:** Whenever a real bug class is fixed, add a 1-line check to `scripts/harness/audit_gaps.py` (or `scenario_check.py`) and record it in `docs/CODING_HARNESS.md`.
9. **Keep graph fresh & parallelize cleanly:** Run `graphify update .` after code edits. Do single-file edits directly; spawn parallel subagents only for 2+ independent non-overlapping file sets. Suggest `/compact` after big audits or completed phases.
