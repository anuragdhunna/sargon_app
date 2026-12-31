#!/usr/bin/env python3
"""Fast static invariant checker for sargon_app operational exceptions.

Stdlib only, <1s. Scans lib/, firestore.rules, and database.rules.json.

Usage:
  python3 scripts/harness/scenario_check.py
  python3 scripts/harness/scenario_check.py --strict
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LIB_DIR = ROOT / "lib"
FIRESTORE_RULES = ROOT / "firestore.rules"
RTDB_RULES = ROOT / "database.rules.json"


def _dart_files() -> list[Path]:
    return sorted(LIB_DIR.rglob("*.dart"))


def _count_pattern(files: list[Path], pattern: re.Pattern[str]) -> tuple[int, list[str]]:
    total = 0
    hits: list[str] = []
    for path in files:
        text = path.read_text(encoding="utf-8", errors="ignore")
        matches = len(pattern.findall(text))
        if matches:
            total += matches
            hits.append(f"{path.relative_to(ROOT)} ({matches})")
    return total, hits


def _check_bill_to_room_excluded() -> tuple[bool, str]:
    billing = ROOT / "lib/core/models/billing_models.dart"
    if not billing.exists():
        return False, "billing_models.dart missing"
    text = billing.read_text(encoding="utf-8", errors="ignore")
    m = re.search(
        r"get\s+paidAmount\s*=>[\s\S]{0,220}?!=\s*PaymentMethod\.billToRoom",
        text,
    )
    if m:
        return True, "Bill.paidAmount excludes PaymentMethod.billToRoom"
    return False, "Bill.paidAmount does not visibly exclude PaymentMethod.billToRoom"


def _check_firestore_default_deny() -> tuple[bool, str]:
    if not FIRESTORE_RULES.exists():
        return False, "firestore.rules missing"
    text = FIRESTORE_RULES.read_text(encoding="utf-8", errors="ignore")
    has_global = bool(
        re.search(
            r"match\s+/\{document=\*\*\}\s*\{\s*allow\s+read,\s*write:\s*if\s+false;",
            text,
        )
    )
    has_immutable_audit = len(re.findall(r"allow\s+update,\s*delete:\s*if\s+false;", text))
    if has_global and has_immutable_audit >= 1:
        return True, f"global default deny OK, immutable audit rules: {has_immutable_audit}"
    if has_global:
        return False, "global default deny OK, missing immutable audit rule"
    return False, "missing global default deny (match /{document=**})"


def _check_rtdb_deny_all() -> tuple[bool, str]:
    if not RTDB_RULES.exists():
        return False, "database.rules.json missing"
    try:
        data = json.loads(RTDB_RULES.read_text(encoding="utf-8"))
        rules = data.get("rules", {})
        if rules.get(".read") is False and rules.get(".write") is False and len(rules) == 2:
            return True, "legacy RTDB locked (.read: false, .write: false)"
        return False, f"unexpected RTDB rules: {rules}"
    except Exception as exc:  # pragma: no cover
        return False, f"failed to parse database.rules.json: {exc}"


def main() -> int:
    parser = argparse.ArgumentParser(description="Static operational exception invariant checker")
    parser.add_argument(
        "--strict",
        action="store_true",
        help="Exit non-zero if any check warns",
    )
    args = parser.parse_args()

    files = _dart_files()
    inv_files = [p for p in files if "inventory" in str(p)]

    checks: list[tuple[str, bool, str]] = []

    tx_total, tx_hits = _count_pattern(files, re.compile(r"\brunTransaction\s*\("))
    inv_tx_total, _ = _count_pattern(inv_files, re.compile(r"\brunTransaction\s*\("))
    checks.append((
        "runTransaction (inventory/critical)",
        inv_tx_total > 0,
        f"{tx_total} total ({inv_tx_total} in inventory) across {len(tx_hits)} file(s)",
    ))

    db_files = [
        p for p in files
        if "core/services/" in p.as_posix() or "core/repositories/" in p.as_posix()
    ]
    del_total, del_hits = _count_pattern(db_files, re.compile(r"\bisDeleted\b"))
    checks.append((
        "isDeleted filtering (DB/repos)",
        del_total > 0,
        f"{del_total} refs across {len(del_hits)} file(s)",
    ))

    tr_total, tr_hits = _count_pattern(files, re.compile(r"\btransferOrdersToTable\b"))
    checks.append((
        "transferOrdersToTable",
        tr_total > 0,
        f"{tr_total} refs across {len(tr_hits)} file(s)",
    ))

    co_total, co_hits = _count_pattern(files, re.compile(r"\bcancelOrderItem\b"))
    checks.append((
        "cancelOrderItem",
        co_total > 0,
        f"{co_total} refs across {len(co_hits)} file(s)",
    ))

    btr_ok, btr_msg = _check_bill_to_room_excluded()
    checks.append(("billToRoom excluded from paidAmount", btr_ok, btr_msg))

    aud_total, aud_hits = _count_pattern(files, re.compile(r"\bAuditService\b"))
    checks.append((
        "AuditService usage",
        aud_total >= 5,
        f"{aud_total} refs across {len(aud_hits)} file(s)",
    ))

    fs_ok, fs_msg = _check_firestore_default_deny()
    checks.append(("firestore.rules default deny", fs_ok, fs_msg))

    rtdb_ok, rtdb_msg = _check_rtdb_deny_all()
    checks.append(("database.rules.json deny-all", rtdb_ok, rtdb_msg))

    passed = 0
    warned = 0
    print(f"scenario_check ({len(files)} dart files scanned)")
    for name, ok, detail in checks:
        status = "PASS" if ok else "WARN"
        if ok:
            passed += 1
        else:
            warned += 1
        print(f"  [{status}] {name}: {detail}")

    print(f"Summary: {passed} PASS, {warned} WARN")
    if args.strict and warned > 0:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
