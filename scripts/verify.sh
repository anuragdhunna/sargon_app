#!/usr/bin/env bash
set -euo pipefail

# Compact verification runner for sargon_app.
# Usage: ./scripts/verify.sh

ANALYZE_OUT="$(mktemp)"
TEST_OUT="$(mktemp)"
trap 'rm -f "$ANALYZE_OUT" "$TEST_OUT"' EXIT

echo "==> flutter analyze --no-pub"
ANALYZE_STATUS=0
flutter analyze --no-pub >"$ANALYZE_OUT" 2>&1 || ANALYZE_STATUS=$?

ERRORS=$(grep -cE '^\s*error\b' "$ANALYZE_OUT" || true)
WARNINGS=$(grep -cE '^\s*warning\b' "$ANALYZE_OUT" || true)
INFOS=$(grep -cE '^\s*info\b' "$ANALYZE_OUT" || true)
echo "    errors: ${ERRORS} | warnings: ${WARNINGS} | infos: ${INFOS}"

if [ "$ERRORS" -gt 0 ] || [ "$WARNINGS" -gt 0 ]; then
  grep -E '^\s*(error|warning)\b' "$ANALYZE_OUT" | head -n 40
fi

echo "==> flutter test --no-pub -r compact"
TEST_STATUS=0
flutter test --no-pub -r compact >"$TEST_OUT" 2>&1 || TEST_STATUS=$?

# Show last summary line (strip CR progress updates)
tr '\r' '\n' <"$TEST_OUT" | grep -E 'All tests passed!|Some tests failed\.|\+[0-9]+.*-' | tail -n 5 || true
if [ "$TEST_STATUS" -ne 0 ]; then
  tr '\r' '\n' <"$TEST_OUT" | grep -E '\[E\]|Expected:|Actual:|ERROR|Exception' | head -n 40 || true
fi

if [ "$ERRORS" -gt 0 ] || [ "$ANALYZE_STATUS" -ne 0 ] && [ "$ERRORS" -gt 0 ]; then
  exit 1
fi
if [ "$TEST_STATUS" -ne 0 ]; then
  exit "$TEST_STATUS"
fi
echo "==> verify.sh PASSED"
