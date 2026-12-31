#!/usr/bin/env python3
"""Compact Flutter analyzer and test runner for sargon_app.

Usage:
  python3 scripts/harness/verify.py
  python3 scripts/harness/verify.py --test test/features/orders/
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ERROR_RE = re.compile(r"^\s*error\s*[•\-]")
WARN_RE = re.compile(r"^\s*warning\s*[•\-]")
INFO_RE = re.compile(r"^\s*info\s*[•\-]")
FAIL_RE = re.compile(r"\[E\]|Expected:|Actual:|ERROR|Exception")
SUMMARY_RE = re.compile(r"All tests passed!|Some tests failed\.|\+\d+.*-")


def run(cmd: list[str]) -> tuple[int, str]:
    proc = subprocess.run(
        cmd,
        cwd=ROOT,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        check=False,
    )
    return proc.returncode, proc.stdout


def main() -> int:
    parser = argparse.ArgumentParser(description="Compact analyze + test runner")
    parser.add_argument("--test", dest="test_path", help="Scoped test file or directory")
    args = parser.parse_args()

    print("==> flutter analyze --no-pub")
    analyze_rc, analyze_out = run(["flutter", "analyze", "--no-pub"])
    lines = analyze_out.splitlines()
    errors = [ln.strip() for ln in lines if ERROR_RE.match(ln)]
    warnings = [ln.strip() for ln in lines if WARN_RE.match(ln)]
    infos = [ln.strip() for ln in lines if INFO_RE.match(ln)]
    print(f"    errors: {len(errors)} | warnings: {len(warnings)} | infos: {len(infos)}")

    for ln in (errors + warnings)[:40]:
        print(f"    {ln}")

    test_cmd = ["flutter", "test", "--no-pub", "-r", "compact"]
    if args.test_path:
        test_cmd.append(args.test_path)

    print(f"==> {' '.join(test_cmd)}")
    test_rc, test_out = run(test_cmd)
    norm_lines = test_out.replace("\r", "\n").splitlines()
    summaries = [ln.strip() for ln in norm_lines if SUMMARY_RE.search(ln)]
    for ln in summaries[-5:]:
        print(f"    {ln}")

    if test_rc != 0:
        fails = [ln.strip() for ln in norm_lines if FAIL_RE.search(ln)]
        for ln in fails[:40]:
            print(f"    {ln}")

    failed = bool(errors) or (analyze_rc != 0 and bool(errors)) or test_rc != 0
    if failed:
        print("==> verify.py FAILED")
        return 1
    print("==> verify.py PASSED")
    return 0


if __name__ == "__main__":
    sys.exit(main())
