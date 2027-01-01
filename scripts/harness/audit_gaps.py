#!/usr/bin/env python3
"""Fast static gap scanner for sargon_app (<1s, stdlib only).

Usage:
  python3 scripts/harness/audit_gaps.py
  python3 scripts/harness/audit_gaps.py --changed
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

NULL_DYNAMIC_RE = re.compile(r"\bnull\s+as\s+dynamic\b")
EMPTY_ON_PRESSED_RE = re.compile(r"\bonPressed\s*:\s*\(\s*\)\s*\{\s*\}")
HARDCODED_TENANT_RE = re.compile(r"""['"](default|persona_hotel)['"]""")
IMAGE_FILE_RE = re.compile(r"\bImage\.file\s*\(")
MOCK_IMAGES_RE = re.compile(r"/mock/images/")
CREATED_BY_INTERP_RE = re.compile(r"""['"]Created by \$""")
INLINE_STATUS_COLOR_RE = re.compile(r"^\s*Color\s+_?\w*StatusColor\s*\(")
RECIPE_GUARD_RE = re.compile(r"recipe\.is(Not)?Empty")
AWAIT_RE = re.compile(r"\bawait\b")
CONTEXT_USE_RE = re.compile(r"\b(Navigator|ScaffoldMessenger|showDialog|showModalBottomSheet|context\.read|context\.watch|context\.go|context\.push|Theme\.of|MediaQuery\.of)\b")
MOUNTED_RE = re.compile(r"\b(context\.mounted|mounted)\b")


def rel(path: Path) -> str:
    return path.relative_to(ROOT).as_posix()


def get_changed_dart_files() -> list[Path]:
    files: set[str] = set()
    for cmd in (
        ["git", "diff", "--name-only"],
        ["git", "diff", "--cached", "--name-only"],
    ):
        proc = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, check=False)
        for line in proc.stdout.splitlines():
            line = line.strip()
            if line.endswith(".dart"):
                files.add(line)
    return sorted(ROOT / f for f in files if (ROOT / f).is_file())


def collect_lib_dart_files() -> list[Path]:
    return sorted(p for p in (ROOT / "lib").rglob("*.dart") if p.is_file())


def is_seed_or_model(rel_path: str) -> bool:
    return (
        rel_path.startswith("lib/core/models/")
        or "database_seed" in rel_path
        or "seed_" in rel_path
    )


def find_context_after_await_heuristic(lines: list[str]) -> list[int]:
    hits: list[int] = []
    seen_await = False
    has_mounted_guard = False
    for idx, line in enumerate(lines, start=1):
        stripped = line.strip()
        if stripped.startswith("//"):
            continue
        if re.match(r"^\s*(void|Future<[^>]+>|Future|static|Widget|class|@override)\b", line):
            seen_await = False
            has_mounted_guard = False
        if AWAIT_RE.search(stripped):
            seen_await = True
            has_mounted_guard = False
            continue
        if seen_await and MOUNTED_RE.search(stripped):
            has_mounted_guard = True
            continue
        if seen_await and not has_mounted_guard and CONTEXT_USE_RE.search(stripped):
            hits.append(idx)
            seen_await = False
    return hits


def scan_untested() -> tuple[list[str], list[str]]:
    test_names = {p.name for p in (ROOT / "test").rglob("*_test.dart")} if (ROOT / "test").exists() else set()
    cubits = sorted((ROOT / "lib").rglob("*_cubit.dart"))
    untested_cubits = [
        rel(c) for c in cubits
        if f"{c.stem}_test.dart" not in test_names
    ]
    models_dir = ROOT / "lib" / "core" / "models"
    skip_models = {"models.dart", "base_entity.dart"}
    models = sorted(p for p in models_dir.glob("*.dart") if p.name not in skip_models) if models_dir.exists() else []
    untested_models = [
        rel(m) for m in models
        if f"{m.stem}_test.dart" not in test_names
    ]
    return untested_cubits, untested_models


def main() -> int:
    parser = argparse.ArgumentParser(description="Static gap audit for sargon_app")
    parser.add_argument("--changed", action="store_true", help="Scan only git diff Dart files")
    args = parser.parse_args()

    targets = get_changed_dart_files() if args.changed else collect_lib_dart_files()
    if args.changed and not targets:
        print("==> audit_gaps.py (--changed): no modified .dart files")
        return 0

    over_400: list[tuple[str, int]] = []
    over_500: list[tuple[str, int]] = []
    null_dyn: list[str] = []
    empty_press: list[str] = []
    hardcoded: list[str] = []
    image_file: list[str] = []
    mock_images: list[str] = []
    created_by_interp: list[str] = []
    inline_status_colors: list[str] = []
    recipe_guard_notes: list[str] = []
    ctx_async: list[str] = []

    for path in targets:
        rp = rel(path)
        text = path.read_text(encoding="utf-8", errors="ignore")
        lines = text.splitlines()
        n = len(lines)
        if n > 500:
            over_500.append((rp, n))
        elif n > 400:
            over_400.append((rp, n))

        for idx, line in enumerate(lines, start=1):
            stripped = line.strip()
            if stripped.startswith("//"):
                continue
            if NULL_DYNAMIC_RE.search(line):
                null_dyn.append(f"{rp}:{idx}")
            if EMPTY_ON_PRESSED_RE.search(line):
                empty_press.append(f"{rp}:{idx}")
            if not is_seed_or_model(rp) and HARDCODED_TENANT_RE.search(line):
                hardcoded.append(f"{rp}:{idx} ({stripped[:60]})")
            if IMAGE_FILE_RE.search(line):
                image_file.append(f"{rp}:{idx}")
            if MOCK_IMAGES_RE.search(line):
                mock_images.append(f"{rp}:{idx}")
            if CREATED_BY_INTERP_RE.search(line):
                created_by_interp.append(f"{rp}:{idx} ({stripped[:60]})")
            if rp.endswith("_screen.dart") and INLINE_STATUS_COLOR_RE.search(line):
                inline_status_colors.append(f"{rp}:{idx} ({stripped[:60]})")

        if rp.endswith("menu_form_screen.dart") and not RECIPE_GUARD_RE.search(text):
            recipe_guard_notes.append(f"{rp}: missing recipe.isEmpty/recipe.isNotEmpty guard")

        if rp.startswith("lib/"):
            for ln in find_context_after_await_heuristic(lines):
                ctx_async.append(f"{rp}:{ln}")

    scope = f"--changed ({len(targets)} files)" if args.changed else f"all lib ({len(targets)} files)"
    print(f"==> audit_gaps.py [{scope}]")
    print(f"    >400 lines (HARD LIMIT): {len(over_500) + len(over_400)} (>500: {len(over_500)}, 401-500: {len(over_400)})")
    print(f"    null as dynamic: {len(null_dyn)} | empty onPressed: {len(empty_press)}")
    print(f"    hardcoded 'default'/'persona_hotel': {len(hardcoded)}")
    print(f"    Image.file(: {len(image_file)} | /mock/images/: {len(mock_images)} | 'Created by $': {len(created_by_interp)}")
    print(f"    inline status-color helpers in screens: {len(inline_status_colors)}")
    print(f"    BuildContext-after-await (heuristic): {len(ctx_async)}")

    if over_500 or over_400:
        print("  [>400 lines — split into sub-files]")
        for rp, n in sorted(over_500 + over_400, key=lambda x: -x[1])[:12]:
            print(f"    {n:4d}  {rp}")
    if inline_status_colors:
        print("  [inline status-color helpers — move to lib/theme/status_colors.dart]")
        for hit in inline_status_colors[:10]:
            print(f"    {hit}")
    if null_dyn:
        print("  [null as dynamic]")
        for hit in null_dyn[:10]:
            print(f"    {hit}")
    if empty_press:
        print("  [empty onPressed]")
        for hit in empty_press[:10]:
            print(f"    {hit}")
    if hardcoded:
        print("  [hardcoded tenant]")
        for hit in hardcoded[:10]:
            print(f"    {hit}")
    if image_file:
        print("  [Image.file( — crashes on Flutter Web]")
        for hit in image_file[:10]:
            print(f"    {hit}")
    if mock_images:
        print("  [/mock/images/]")
        for hit in mock_images[:10]:
            print(f"    {hit}")
    if created_by_interp:
        print("  ['Created by $' nullable interpolation risk]")
        for hit in created_by_interp[:10]:
            print(f"    {hit}")
    if recipe_guard_notes:
        print("  [empty recipe check note]")
        for note in recipe_guard_notes:
            print(f"    {note}")
    if ctx_async:
        print("  [context after await heuristic]")
        for hit in ctx_async[:10]:
            print(f"    {hit}")

    if not args.changed:
        untested_cubits, untested_models = scan_untested()
        print(f"    untested cubits: {len(untested_cubits)} | untested models: {len(untested_models)}")
        if untested_cubits:
            print("  [untested cubits] " + ", ".join(Path(c).stem for c in untested_cubits))
        if untested_models:
            print("  [untested models] " + ", ".join(Path(m).stem for m in untested_models))

    return 0


if __name__ == "__main__":
    sys.exit(main())
