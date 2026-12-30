# Token-Efficient Coding Harness Rules

Follow `docs/CODING_HARNESS.md` on every task:

1. **Pre-read cheaply:** Query `graphify query "<topic>"` + check `ARCHITECTURE.md` headers (`grep -n '^#' ARCHITECTURE.md`) before reading raw files. Never scan 20 files to get oriented.
2. **Minimal diffs (`ponytail`):** Touch only what the task needs. Reuse `lib/component/`, `lib/core/widgets/`, `lib/core/models/`, and `AppPhoneField`. No business logic in widgets.
3. **File size & hygiene:** Keep files under 400–600 lines. Use `hotels/{hotelId}/...` for tenant collections, update `firestore.rules` for new screens/collections, and guard `BuildContext` after `await`.
4. **Compact verification:** Run `./scripts/verify.sh` instead of pasting raw `flutter analyze` / `flutter test` logs. Target a single test file during iteration, then run `./scripts/verify.sh` once at the end.
5. **Keep graph fresh:** Run `graphify update .` after code edits.
6. **Parallelize cleanly:** Do single-file edits directly; spawn parallel subagents only for 2+ independent non-overlapping file sets. Suggest `/compact` after big audits or completed phases.
