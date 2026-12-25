#!/usr/bin/env bash
# kit-sync.sh — maintainer sync after git pull (KBAS kit clone)
# Author: Gautam V · Release: see repo-root VERSION
#
# Relinks ~/.claude/skills and ~/.copilot/skills to this clone and runs kit linters.
# Onboarded projects still need /kbas-upgrade to bump kbas_version.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "[kbas] kit-sync — VERSION $(tr -d '[:space:]' < VERSION)"

"${ROOT}/install.sh"

node scripts/lint-templates.mjs
./scripts/lint-prompt-structure.sh
python3 -c "import json; json.load(open('lib/schema/agents.config.schema.json'))"

if [[ -x scripts/check-repo-hygiene.sh ]]; then
  ./scripts/check-repo-hygiene.sh
fi

echo "[kbas] kit-sync complete. Tag release: v$(tr -d '[:space:]' < VERSION)"
