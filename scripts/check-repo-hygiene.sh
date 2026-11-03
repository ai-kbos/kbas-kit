#!/usr/bin/env bash
# Fail if tracked content contains forbidden tokens (OSS hygiene).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PATTERN='(gstack|bmad|BMAD|<your-org>|/Users/[a-zA-Z])'
FAIL=0

while IFS= read -r -d '' f; do
  if grep -qE "$PATTERN" "$f" 2>/dev/null; then
    echo "HYGIENE FAIL: $f"
    grep -nE "$PATTERN" "$f" | head -5
    FAIL=1
  fi
done < <(git ls-files -z)

if [[ "$FAIL" -ne 0 ]]; then
  echo "check-repo-hygiene: violations found"
  exit 1
fi

echo "check-repo-hygiene: ok"
