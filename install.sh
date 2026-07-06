#!/usr/bin/env bash
# aisdlc installer — AI-SDLC onboarding prompt-set
# Author: Gautam V · Release: see repo-root VERSION
#
# Symlinks the meta prompts (prompt-set/*) into the user-level Claude Code skills dir
# so that any project workspace can invoke `/aisdlc-onboard`, `/aisdlc-discover`, etc.
#
# Idempotent: safe to re-run after `git pull`.

set -euo pipefail

AISDLC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_SKILLS_DIR="${HOME}/.claude/skills"
DRY_RUN="${DRY_RUN:-0}"

log()  { printf '\033[1;36m[aisdlc]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[aisdlc]\033[0m %s\n' "$*" >&2; }
err()  { printf '\033[1;31m[aisdlc]\033[0m %s\n' "$*" >&2; }

run() {
  if [[ "$DRY_RUN" == "1" ]]; then
    printf '  (dry-run) %s\n' "$*"
  else
    eval "$@"
  fi
}

ensure_dir() {
  if [[ ! -d "$1" ]]; then
    log "creating $1"
    run "mkdir -p '$1'"
  fi
}

link() {
  local src="$1" dst="$2"
  if [[ -L "$dst" ]]; then
    local cur; cur="$(readlink "$dst")"
    if [[ "$cur" == "$src" ]]; then
      log "ok    : $dst"
      return 0
    fi
    warn "relink: $dst (was → $cur)"
    run "rm '$dst'"
  elif [[ -e "$dst" ]]; then
    err "exists (not symlink): $dst — refusing to overwrite. Move it aside and re-run."
    return 1
  fi
  log "link  : $dst → $src"
  run "ln -s '$src' '$dst'"
}

main() {
  log "aisdlc (Gautam V) — $(cat "$AISDLC_DIR/VERSION" 2>/dev/null || echo unknown)"
  log "source : $AISDLC_DIR"
  log "target : $CLAUDE_SKILLS_DIR"
  [[ "$DRY_RUN" == "1" ]] && warn "DRY_RUN=1 — nothing will be written"

  ensure_dir "$CLAUDE_SKILLS_DIR"

  # 1) Symlink each meta prompt (prompt-set/*) into ~/.claude/skills/
  for prompt_dir in "$AISDLC_DIR"/prompt-set/*/; do
    [[ -d "$prompt_dir" ]] || continue
    local name; name="$(basename "$prompt_dir")"
    link "$prompt_dir" "$CLAUDE_SKILLS_DIR/$name"
  done

  # 2) Symlink shared lib (templates, questions, schema, role templates, emitters)
  link "$AISDLC_DIR/lib" "$CLAUDE_SKILLS_DIR/_aisdlc-lib"
  link "$AISDLC_DIR/persona.md" "$CLAUDE_SKILLS_DIR/_aisdlc-persona.md"

  log ""
  log "done. invoke from any workspace:"
  log "  > /aisdlc-guide            # not sure which skill? start here"
  log "  > /aisdlc-onboard          # greenfield or brownfield, asks first"
  log "  > /aisdlc-generate         # render Claude/Cursor/Copilot files from canonical source"
  log "  > /aisdlc-refresh-kb       # is the KB still true to the code?"
  log "  > /aisdlc-refresh-skills   # are generated prompts still true to config/KB/kit?"
  log "  > /aisdlc-upgrade          # adopt a newer aisdlc kit release"
  log "  > /aisdlc-enforce          # optional: PR template, hooks, CI gates"
}

main "$@"
