#!/usr/bin/env bash
# Scope floor — same thresholds as agents.config.yaml.conventions.scope_floor
# Used by: .husky/pre-push, .husky/commit-msg, .github/workflows/ci.yml (pr mode)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

CONFIG="${ROOT}/agents.config.yaml"
if [[ ! -f "$CONFIG" ]]; then
  echo "scope-floor-check: no agents.config.yaml — skip"
  exit 0
fi

ENABLED=$(ruby -ryaml -e 'c=YAML.load_file(ARGV[0]); v=c.dig("conventions","scope_floor","enabled"); print v == false ? "false" : "true"' "$CONFIG")
if [[ "$ENABLED" = "false" ]]; then
  echo "scope_floor disabled — pass"
  exit 0
fi

MAX_FILES=$(ruby -ryaml -e 'c=YAML.load_file(ARGV[0]); print c.dig("conventions","scope_floor","max_files") || 1' "$CONFIG")
MAX_LOC=$(ruby -ryaml -e 'c=YAML.load_file(ARGV[0]); print c.dig("conventions","scope_floor","max_loc") || 25' "$CONFIG")

MODE=${1:-pre-push}
shift || true

over_floor=0
fail() {
  echo "$1" >&2
  exit 1
}

check_counts() {
  local files=$1 loc=$2
  over_floor=0
  [[ "$files" -gt "$MAX_FILES" ]] && over_floor=1
  [[ "$loc" -gt "$MAX_LOC" ]] && over_floor=1
  echo "scope_floor: files=$files (max $MAX_FILES), loc=$loc (max $MAX_LOC), over=$over_floor"
}

has_artifact_link() {
  local text=$1
  echo "$text" | grep -qE 'LLD-[0-9]+|ADR-[0-9]+'
}

diff_stats_since_base() {
  local base=$1
  local include_cached=${2:-0}
  local numstat
  numstat=$(git diff --numstat "$base"...HEAD 2>/dev/null || true)
  if [[ "$include_cached" -eq 1 ]]; then
    numstat=$(printf '%s\n' "$numstat" "$(git diff --cached --numstat 2>/dev/null || true)")
  fi
  FILES=$(echo "$numstat" | awk 'NF==3 {c++} END {print c+0}')
  LOC=$(echo "$numstat" | awk 'NF==3 {s+=$1+$2} END {print s+0}')
}

if [[ "$MODE" = "commit-msg" ]]; then
  MSG_FILE=$1
  BASE="${SCOPE_FLOOR_BASE:-origin/main}"
  if ! git rev-parse --verify "$BASE" >/dev/null 2>&1; then
    BASE="${SCOPE_FLOOR_BASE:-origin/master}"
  fi
  if ! git rev-parse --verify "$BASE" >/dev/null 2>&1; then
    echo "scope-floor-check: no $BASE — skip commit-msg (fetch origin first)"
    exit 0
  fi
  MERGE_BASE=$(git merge-base HEAD "$BASE" 2>/dev/null || echo "$BASE")
  diff_stats_since_base "$MERGE_BASE" 1
  check_counts "$FILES" "$LOC"
  if [[ "$over_floor" -eq 0 ]]; then
    echo "PASS: within scope floor"
    exit 0
  fi
  PENDING=$(cat "$MSG_FILE" 2>/dev/null || true)
  COMMIT_TEXT=$(git log "$MERGE_BASE..HEAD" --format=%B 2>/dev/null || true)
  COMBINED=$(printf '%s\n%s' "$COMMIT_TEXT" "$PENDING")
  if has_artifact_link "$COMBINED"; then
    echo "PASS: over-floor but LLD-NNNN or ADR-NNNN in branch commits or this message"
    exit 0
  fi
  fail "FAIL: branch diff exceeds scope_floor ($FILES files, $LOC LOC). Add LLD-NNNN or ADR-NNNN to commit message footer before push; PR description must include it for ci/scope-floor-link."
fi

if [[ "$MODE" = "pr" ]]; then
  PR_NUM=$1
  REPO=$2
  PR_JSON=$(gh pr view "$PR_NUM" --repo "$REPO" --json files,additions,deletions,labels,body)
  FILES=$(echo "$PR_JSON" | ruby -rjson -e 'd=JSON.parse(STDIN.read); puts d["files"].length')
  ADDS=$(echo "$PR_JSON" | ruby -rjson -e 'd=JSON.parse(STDIN.read); puts d["additions"]')
  DELS=$(echo "$PR_JSON" | ruby -rjson -e 'd=JSON.parse(STDIN.read); puts d["deletions"]')
  LOC=$(( ADDS + DELS ))
  LABELS=$(echo "$PR_JSON" | ruby -rjson -e 'd=JSON.parse(STDIN.read); puts d["labels"].map{_1["name"]}.join(",")')
  BODY=$(echo "$PR_JSON" | ruby -rjson -e 'd=JSON.parse(STDIN.read); puts d["body"].to_s')
  check_counts "$FILES" "$LOC"
  HAS_BYPASS=$(echo "$LABELS" | grep -E '(^|,)(trivial|hotfix)(,|$)' || true)
  if [[ -n "$HAS_BYPASS" && "$over_floor" -eq 1 ]]; then
    fail "FAIL: trivial/hotfix label but diff exceeds scope_floor"
  fi
  if [[ -n "$HAS_BYPASS" ]]; then
    echo "PASS: below-floor bypass (trivial/hotfix)"
    exit 0
  fi
  if [[ "$over_floor" -eq 1 ]] && ! has_artifact_link "$BODY"; then
    fail "FAIL: over-floor PR missing LLD-NNNN or ADR-NNNN in description"
  fi
  echo "PASS"
  exit 0
fi

# pre-push — block before remote sees the commit
BASE="${SCOPE_FLOOR_BASE:-origin/main}"
if ! git rev-parse --verify "$BASE" >/dev/null 2>&1; then
  BASE="${SCOPE_FLOOR_BASE:-origin/master}"
fi
if ! git rev-parse --verify "$BASE" >/dev/null 2>&1; then
  echo "scope-floor-check: no $BASE — skip (fetch origin first)"
  exit 0
fi

MERGE_BASE=$(git merge-base HEAD "$BASE" 2>/dev/null || echo "$BASE")
diff_stats_since_base "$MERGE_BASE" 0
check_counts "$FILES" "$LOC"

if [[ "$over_floor" -eq 0 ]]; then
  echo "PASS: within scope floor"
  exit 0
fi

COMMIT_TEXT=$(git log "$MERGE_BASE..HEAD" --format=%B 2>/dev/null || true)
if has_artifact_link "$COMMIT_TEXT"; then
  echo "PASS: over-floor but commit message(s) cite LLD-NNNN or ADR-NNNN"
  exit 0
fi

fail "FAIL: push exceeds scope_floor ($FILES files, $LOC LOC). Add LLD-NNNN or ADR-NNNN to commit message(s), or split the PR. CI also requires it in the PR description."