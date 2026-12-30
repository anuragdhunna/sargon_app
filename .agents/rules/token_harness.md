# Token-Efficient Coding Harness Rules

Follow `docs/CODING_HARNESS.md` on every task:

1. **Pre-read cheaply:** Check [`docs/QUICK_LINKS.md`](file:///Users/anuragdhunna/Downloads/Workspaces/sargon_app/docs/QUICK_LINKS.md) for 1-lookup links, then query `graphify query "<topic>"` + `ARCHITECTURE.md` headers (`grep -n '^#' ARCHITECTURE.md`). Never scan 20 files to get oriented.
2. **Minimal diffs (`ponytail`):** Touch only what the task needs. Reuse `lib/component/`, `lib/core/widgets/`, `lib/core/models/`, and `AppPhoneField`. No business logic in widgets.
3. **File size & hygiene:** Keep files under 400–600 lines. Use `hotels/{hotelId}/...` for tenant collections, update `firestore.rules` for new screens/collections, and guard `BuildContext` after `await`.
4. **Compact verification:** Use the Python harness (`scripts/harness/`, stdlib only) instead of dumping raw Flutter logs:
   - `python3 scripts/harness/preflight.py` (one-command gate: `audit_gaps.py --changed` + `verify.py`)
   - `python3 scripts/harness/verify.py [--test <path>]` (compact analyze + test)
   - `python3 scripts/harness/audit_gaps.py [--changed]` (fast <1s static gap scan)
   - `python3 scripts/harness/quick_links.py` (regenerate `docs/QUICK_LINKS.md` after adding routes/screens/cubits/models/components)
5. **Keep graph fresh:** Run `graphify update .` after code edits.
6. **Parallelize cleanly:** Do single-file edits directly; spawn parallel subagents only for 2+ independent non-overlapping file sets. Suggest `/compact` after big audits or completed phases.
