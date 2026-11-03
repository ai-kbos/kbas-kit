#!/usr/bin/env bash
# Fail if tracked content contains forbidden tokens (OSS hygiene).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PATTERN='(gstack|bmad|BMAD|<your-org>|/Users/[a-zA-Z])'

if git grep -nE "$PATTERN" -- . ':!*.pdf' ':!scripts/check-repo-hygiene.sh' 2>/dev/null; then
  echo "check-repo-hygiene: violations found"
  exit 1
fi

# Only aisdlc-guide may remain under prompt-set/aisdlc-* (v3 rename → kbas-*).
shopt -s nullglob
legacy=(prompt-set/aisdlc-*)
shopt -u nullglob
for p in "${legacy[@]}"; do
  case "$p" in
    prompt-set/aisdlc-guide) continue ;;
    *) echo "check-repo-hygiene: stale prompt dir $p (delete; use kbas-* or aisdlc-guide only)"; exit 1 ;;
  esac
done

echo "check-repo-hygiene: ok"
