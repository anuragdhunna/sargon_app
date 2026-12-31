#!/usr/bin/env python3
"""One-command preflight gate: audit_gaps.py --changed + verify.py.

Usage:
  python3 scripts/harness/preflight.py
  python3 scripts/harness/preflight.py --test test/features/orders/
"""

from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent


def main() -> int:
    parser = argparse.ArgumentParser(description="Preflight gate for sargon_app")
    parser.add_argument("--test", dest="test_path", help="Optional scoped test path for verify.py")
    args = parser.parse_args()

    audit_rc = subprocess.run(
        [sys.executable, str(HERE / "audit_gaps.py"), "--changed"],
        check=False,
    ).returncode

    verify_cmd = [sys.executable, str(HERE / "verify.py")]
    if args.test_path:
        verify_cmd += ["--test", args.test_path]
    verify_rc = subprocess.run(verify_cmd, check=False).returncode

    if audit_rc != 0 or verify_rc != 0:
        print("==> preflight.py FAILED")
        return 1
    print("==> preflight.py PASSED")
    return 0


if __name__ == "__main__":
    sys.exit(main())
