#!/usr/bin/env bash
# test-install.sh — hermetic install.sh tests (temp HOME, no network). LLD-0006 §9.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALL="$ROOT/install.sh"
PASS=0 FAIL=0
SKILLS=()
for d in "$ROOT"/prompt-set/*/; do d="${d%/}"; SKILLS+=("${d##*/}"); done

export KBAS_NO_BANNER=1 KBAS_NO_SPINNER=1
unset KBAS_TARGETS DRY_RUN KBAS_VERBOSE

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fresh_home() { HOME="$TMP/home-$1"; rm -rf "$HOME"; mkdir -p "$HOME"; export HOME; }

pass() { PASS=$((PASS + 1)); printf 'ok   %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf 'FAIL %s\n' "$1"; [[ -f "$TMP/out" ]] && sed 's/^/     | /' "$TMP/out"; }

# run_install <expected-exit> [args...]; env passed by caller
run_install() {
  local want="$1"; shift
  local got=0
  bash "$INSTALL" "$@" >"$TMP/out" 2>&1 || got=$?
  [[ "$got" == "$want" ]] || { echo "exit $got, want $want" >>"$TMP/out"; return 1; }
}

root_complete() {
  local dir="$1" n
  for n in "${SKILLS[@]}"; do
    [[ -L "$dir/$n" && "$(readlink "$dir/$n")" == "$ROOT/prompt-set/$n" ]] || return 1
  done
  [[ "$(readlink "$dir/_kbas-lib")" == "$ROOT/lib" ]] || return 1
  [[ "$(readlink "$dir/_kbas-persona.md")" == "$ROOT/persona.md" ]] || return 1
}

no_kit_links() {
  local e
  [[ -d "$1" ]] || return 0
  for e in "$1"/*; do
    [[ -L "$e" ]] || continue
    case "$(readlink "$e")" in "$ROOT"|"$ROOT"/*) return 1 ;; esac
  done
}

t1() {
  fresh_home 1
  run_install 0 && root_complete "$HOME/.claude/skills" && root_complete "$HOME/.copilot/skills"
}

t2() {
  fresh_home 2
  run_install 0 && run_install 0 && grep -q '0 new · 0 updated' "$TMP/out" \
    && ! grep -qE '[1-9][0-9]* (new|updated) ·' "$TMP/out"
}

t3() {
  fresh_home 3
  mkdir -p "$HOME/.copilot/skills/kbas-onboard"
  run_install 0 && root_complete "$HOME/.claude/skills" && grep -q 'skipped Copilot/kbas-onboard' "$TMP/out" \
    && [[ ! -L "$HOME/.copilot/skills/kbas-onboard" ]]
}

t4() {
  fresh_home 4
  mkdir -p "$HOME/.copilot/skills/kbas-onboard"
  KBAS_TARGETS=claude,copilot run_install 1 && grep -q 'blocked Copilot/kbas-onboard' "$TMP/out"
}

t5() {
  fresh_home 5
  KBAS_TARGETS=claude run_install 0 && root_complete "$HOME/.claude/skills" && [[ ! -e "$HOME/.copilot" ]]
}

t6() {
  fresh_home 6
  run_install 0 || return 1
  mkdir -p "$HOME/.copilot/skills/my-skill" "$TMP/elsewhere"
  ln -s "$TMP/elsewhere" "$HOME/.claude/skills/foreign"
  run_install 0 --uninstall || return 1
  no_kit_links "$HOME/.claude/skills" && no_kit_links "$HOME/.copilot/skills" \
    && [[ -L "$HOME/.claude/skills/foreign" && -d "$HOME/.copilot/skills/my-skill" ]]
}

t7() {
  fresh_home 7
  DRY_RUN=1 run_install 0 || return 1
  [[ ! -e "$HOME/.claude" && ! -e "$HOME/.copilot" ]] || return 1
  run_install 0 && DRY_RUN=1 run_install 0 --uninstall && root_complete "$HOME/.claude/skills"
}

t8() {
  fresh_home 8
  KBAS_TARGETS=bogus run_install 2 && run_install 2 --nope
}

t9() {
  fresh_home 9
  KBAS_TARGETS=copilot run_install 0 && root_complete "$HOME/.copilot/skills" && [[ ! -e "$HOME/.claude" ]] \
    && KBAS_TARGETS=copilot run_install 0 --uninstall && no_kit_links "$HOME/.copilot/skills" && [[ ! -e "$HOME/.claude" ]]
}

check() { if "$1"; then pass "$2"; else fail "$2"; fi; }

check t1 "1 default install links both roots"
check t2 "2 re-run is idempotent"
check t3 "3 blocked copilot entry warns, exit 0 (implicit targets)"
check t4 "4 blocked copilot entry fails, exit 1 (explicit targets)"
check t5 "5 KBAS_TARGETS=claude leaves ~/.copilot untouched"
check t6 "6 --uninstall removes kit links, keeps foreign entries"
check t7 "7 DRY_RUN=1 install/uninstall writes nothing"
check t8 "8 invalid target / argument exits 2"
check t9 "9 KBAS_TARGETS=copilot only touches copilot root"

printf '\ntest-install: %d passed, %d failed\n' "$PASS" "$FAIL"
(( FAIL == 0 ))
