#!/usr/bin/env bash
# KBAS kit installer — Knowledge-base Agent Skills (AI-SDLC methodology)
# Author: Gautam V · Release: see repo-root VERSION
#
# Symlinks the meta prompts (prompt-set/*) into the user-level Claude Code skills dir
# so that any project workspace can invoke `/kbas-onboard`, `/kbas-discover`, etc.
#
# Idempotent: safe to re-run after `git pull`.

set -euo pipefail

KBAS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_SKILLS_DIR="${HOME}/.claude/skills"
DRY_RUN="${DRY_RUN:-0}"

log()  { printf '\033[1;36m[kbas]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[kbas]\033[0m %s\n' "$*" >&2; }
err()  { printf '\033[1;31m[kbas]\033[0m %s\n' "$*" >&2; }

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
  log "KBAS kit (Gautam V) — $(cat "$KBAS_DIR/VERSION" 2>/dev/null || echo unknown)"
  log "source : $KBAS_DIR"
  log "target : $CLAUDE_SKILLS_DIR"
  [[ "$DRY_RUN" == "1" ]] && warn "DRY_RUN=1 — nothing will be written"

  ensure_dir "$CLAUDE_SKILLS_DIR"

  # 1) Symlink each meta prompt (prompt-set/*) into ~/.claude/skills/
  for prompt_dir in "$KBAS_DIR"/prompt-set/*/; do
    [[ -d "$prompt_dir" ]] || continue
    local name; name="$(basename "$prompt_dir")"
    link "$prompt_dir" "$CLAUDE_SKILLS_DIR/$name"
  done

  # 2) Symlink shared lib (templates, questions, schema, role templates, emitters)
  link "$KBAS_DIR/lib" "$CLAUDE_SKILLS_DIR/_kbas-lib"
  link "$KBAS_DIR/persona.md" "$CLAUDE_SKILLS_DIR/_kbas-persona.md"

  log ""
  log "done. invoke from any workspace:"
  log "  > /aisdlc-guide            # not sure which skill? start here"
  log "  > /kbas-onboard          # greenfield or brownfield, asks first"
  log "  > /kbas-generate         # render Claude/Cursor/Copilot files from canonical source"
  log "  > /kbas-refresh-kb       # is the KB still true to the code?"
  log "  > /kbas-refresh-skills   # are generated prompts still true to config/KB/kit?"
  log "  > /kbas-upgrade          # adopt a newer KBAS kit release"
  log "  > /kbas-enforce          # optional: PR template, hooks, CI gates"
}

main "$@"
