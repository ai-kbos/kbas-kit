#!/usr/bin/env bash
# KBAS kit installer — Knowledge-base Agent Skills (AI-SDLC methodology)
# Symlinks prompt-set/* into the personal skill dirs each tool actually scans
# (idempotent; safe after git pull / npm update):
#   ~/.claude/skills/   Claude Code, and Cursor when it loads that folder
#   ~/.copilot/skills/  GitHub Copilot personal agent skills (slash commands)
set -euo pipefail

KBAS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_SKILLS_DIR="${HOME}/.claude/skills"
COPILOT_SKILLS_DIR="${HOME}/.copilot/skills"
DRY_RUN="${DRY_RUN:-0}"

STAT_ok=0 STAT_new=0 STAT_relink=0 STAT_fail=0 STAT_skip=0 STAT_rm=0 STAT_kept=0
SKILL_NAMES=()
TARGETS=()
TARGETS_EXPLICIT=0
ROOT_STRICT=1
ROOT_SUMMARY=()
KIT_VER="" KIT_PKG="" KIT_HOME=""

is_tty() { [[ -t 1 ]]; }

c_cyan()   { printf '\033[1;36m'; }
c_dim()    { printf '\033[2m'; }
c_bold()   { printf '\033[1m'; }
c_green()  { printf '\033[1;32m'; }
c_yellow() { printf '\033[1;33m'; }
c_red()    { printf '\033[1;31m'; }
c_reset()  { printf '\033[0m'; }

log()  { c_cyan; printf '[kbas] '; c_reset; printf '%s\n' "$*"; }
info() { c_dim; printf '[kbas] '; c_reset; printf '%s\n' "$*"; }
ok()   { c_green; printf '[kbas] '; c_reset; printf '✓ %s\n' "$*"; }
warn() { c_yellow; printf '[kbas] '; c_reset; printf '%s\n' "$*" >&2; }
err()  { c_red; printf '[kbas] '; c_reset; printf '%s\n' "$*" >&2; }
hr()   { info "────────────────────────────────────────────────────────────"; }

run() {
  if [[ "$DRY_RUN" == "1" ]]; then
    c_dim; printf '  (dry-run) '; c_reset; printf '%s\n' "$*"
  else
    eval "$@"
  fi
}

progress_line() {
  local cur="$1" total="$2" label="$3" pad
  if is_tty && [[ "${KBAS_NO_SPINNER:-0}" != "1" ]]; then
    printf '\r\033[1;36m[kbas]\033[0m sync  [%s/%s] %s' "$cur" "$total" "$label"
    pad=$((40 - ${#label}))
    (( pad < 0 )) && pad=0
    printf '%*s' "$pad" ''
  else
    info "sync     [$cur/$total] $label"
  fi
}

load_kit_meta() {
  KIT_VER=""
  KIT_PKG='@ai-kbos/kbas-kit'
  KIT_HOME='https://github.com/ai-kbos/kbas-kit#readme'
  if [[ -f "$KBAS_DIR/VERSION" ]]; then
    KIT_VER="$(tr -d '[:space:]' < "$KBAS_DIR/VERSION")"
  fi
  if command -v node >/dev/null 2>&1 && [[ -f "$KBAS_DIR/package.json" ]]; then
    # shellcheck disable=SC2016
    IFS=$'\t' read -r _ver _pkg _home <<< "$(node -e '
      const fs=require("fs"), path=require("path"), p=require(process.argv[1]);
      const root=path.dirname(process.argv[1]);
      const v=(fs.existsSync(path.join(root,"VERSION"))?fs.readFileSync(path.join(root,"VERSION"),"utf8"):p.version).trim();
      process.stdout.write([v,p.name||"@ai-kbos/kbas-kit",p.homepage||"https://github.com/ai-kbos/kbas-kit#readme"].join("\t"));
    ' "$KBAS_DIR/package.json" 2>/dev/null || true)"
    [[ -n "${_ver:-}" ]] && KIT_VER="$_ver"
    [[ -n "${_pkg:-}" ]] && KIT_PKG="$_pkg"
    [[ -n "${_home:-}" ]] && KIT_HOME="$_home"
  fi
  KIT_VER="${KIT_VER:-unknown}"
}

detect_install_source() {
  local resolved global_pkg npm_global
  resolved="$(cd "$KBAS_DIR" && pwd -P 2>/dev/null || pwd)"

  if [[ -d "$KBAS_DIR/.git" ]]; then
    echo "git clone"
    return 0
  fi

  if [[ "$resolved" == *"/node_modules/"* ]]; then
    if [[ "$resolved" == *"/node_modules/@ai-kbos/kbas-kit"* ]]; then
      npm_global="$(npm root -g 2>/dev/null || true)"
      if [[ -n "$npm_global" && "$resolved" == "$npm_global/@ai-kbos/kbas-kit" ]]; then
        echo "npm global"
      else
        echo "npm local"
      fi
      return 0
    fi
    echo "npm (node_modules)"
    return 0
  fi

  if command -v npm >/dev/null 2>&1; then
    global_pkg="$(npm root -g 2>/dev/null)/@ai-kbos/kbas-kit"
    if [[ -d "$global_pkg" ]] && [[ "$(cd "$global_pkg" && pwd -P 2>/dev/null || pwd)" == "$resolved" ]]; then
      echo "npm global"
      return 0
    fi
  fi

  echo "local path"
}

runtime_line() {
  local node_v=""
  if command -v node >/dev/null 2>&1; then
    node_v=" · node $(node -v 2>/dev/null | tr -d 'v')"
  fi
  printf 'bash %s%s' "${BASH_VERSION%%.*}" "$node_v"
}

is_verbose() { [[ "${KBAS_VERBOSE:-0}" == "1" ]]; }

collect_skill_names() {
  SKILL_NAMES=()
  local prompt_dir name
  for prompt_dir in "$KBAS_DIR"/prompt-set/*/; do
    [[ -d "$prompt_dir" ]] || continue
    name="${prompt_dir%/}"; name="${name##*/}"   # pure bash, no subshell
    SKILL_NAMES+=("$name")
  done
}

usage() {
  cat <<'EOF'
KBAS kit — install meta-skills into ~/.claude/skills/ and ~/.copilot/skills/

Usage:
  ./install.sh              Install / refresh symlinks (default)
  ./install.sh --uninstall  Remove symlinks that point into this kit
  DRY_RUN=1 ./install.sh    Print actions only
  kbas install              Same (via npm global bin)

Environment:
  KBAS_TARGETS=claude,copilot
                            Skill roots to manage (default: both). Unset: a
                            blocked Copilot entry only warns. Set: every listed
                            root is strict (blocked entry → exit 1).
  DRY_RUN=1                 No filesystem changes
  KBAS_VERBOSE=1            Log every skill path (default: summary only)
  KBAS_NO_SPINNER=1         Disable in-place progress (CI)
  KBAS_NO_BANNER=1          Plain header (no box art)

After install: open a project workspace and run /aisdlc-guide or /kbas-onboard
in Claude Code, Cursor, or Copilot Chat (new chat after install).
EOF
}

ensure_dir() {
  if [[ ! -d "$1" ]]; then
    log "mkdir  $1"
    run "mkdir -p '$1'"
  fi
}

link() {
  local src="$1" dst="$2" label="${3:-$(basename "$dst")}"
  src="${src%/}"
  if [[ -L "$dst" ]]; then
    local cur
    cur="$(readlink "$dst")"
    cur="${cur%/}"
    if [[ "$cur" == "$src" ]]; then
      ((STAT_ok++)) || true
      is_verbose && ok "$label (unchanged)"
      return 0
    fi
    warn "relink $label (was → $cur)"
    run "rm '$dst'"
    ((STAT_relink++)) || true
  elif [[ -e "$dst" ]]; then
    if (( ROOT_STRICT )); then
      err "blocked $label — exists and is not a symlink: $dst"
      err "        move it aside, then re-run: kbas install"
      ((STAT_fail++)) || true
    else
      warn "skipped $label — exists and is not a symlink: $dst"
      ((STAT_skip++)) || true
    fi
    return 1
  else
    ((STAT_new++)) || true
  fi
  is_verbose && log "link   $label → $src"
  run "ln -s '$src' '$dst'"
}

parse_targets() {
  local raw t
  if [[ -n "${KBAS_TARGETS+x}" ]]; then
    TARGETS_EXPLICIT=1
    raw="$KBAS_TARGETS"
  else
    raw="claude,copilot"
  fi
  IFS=', ' read -r -a TARGETS <<< "$raw"
  if (( ${#TARGETS[@]} == 0 )); then
    err "KBAS_TARGETS is empty (use claude, copilot, or claude,copilot)"
    exit 2
  fi
  for t in "${TARGETS[@]}"; do
    case "$t" in
      claude|copilot) ;;
      *) err "unknown KBAS_TARGETS entry: $t (use claude, copilot)"; exit 2 ;;
    esac
  done
}

has_target() {
  local t
  for t in "${TARGETS[@]}"; do [[ "$t" == "$1" ]] && return 0; done
  return 1
}

target_dir() {
  case "$1" in
    claude)  printf '%s' "$CLAUDE_SKILLS_DIR" ;;
    copilot) printf '%s' "$COPILOT_SKILLS_DIR" ;;
  esac
}

# Claude is the primary root. Copilot is best-effort unless the user asked for it.
target_strict() {
  [[ "$1" == "claude" ]] || (( TARGETS_EXPLICIT ))
}

# Same prompt-set tree in each tool's personal skills root.
# Copilot slash commands come from ~/.copilot/skills/<name>/SKILL.md.
sync_skill_root() {
  local dest="$1" label="$2"
  local total="${#SKILL_NAMES[@]}" cur=0 name prompt_dir
  local n0="$STAT_new" r0="$STAT_relink" o0="$STAT_ok" f0="$STAT_fail" s0="$STAT_skip"

  log "phase  prepare ${label} skills directory"
  ensure_dir "$dest"
  ok "target ready  ${dest}"

  log "phase  sync meta-skills → ${label}"
  for name in "${SKILL_NAMES[@]}"; do
    ((cur++)) || true
    prompt_dir="$KBAS_DIR/prompt-set/$name"
    progress_line "$cur" "$total" "$name"
    link "$prompt_dir" "$dest/$name" "${label}/$name" || true
  done
  is_tty && [[ "${KBAS_NO_SPINNER:-0}" != "1" ]] && printf '\n'

  log "phase  link shared kit assets → ${label}"
  link "$KBAS_DIR/lib" "$dest/_kbas-lib" "${label}/_kbas-lib" || true
  link "$KBAS_DIR/persona.md" "$dest/_kbas-persona.md" "${label}/_kbas-persona.md" || true

  ROOT_SUMMARY+=("$(printf '%-8s %s new · %s updated · %s unchanged · %s blocked · %s skipped' \
    "$label" $((STAT_new - n0)) $((STAT_relink - r0)) $((STAT_ok - o0)) $((STAT_fail - f0)) $((STAT_skip - s0)))")
}

# Removes only symlinks that resolve into this kit; foreign entries are kept.
unlink_skill_root() {
  local dest="$1" label="$2" entry cur
  log "phase  uninstall → ${label}  ${dest}"
  [[ -d "$dest" ]] || { info "absent   ${dest}"; return 0; }
  for entry in "$dest"/*; do
    [[ -L "$entry" ]] || continue
    cur="$(readlink "$entry")"
    if [[ "$cur" == "$KBAS_DIR" || "$cur" == "$KBAS_DIR/"* ]]; then
      is_verbose && log "unlink ${label}/${entry##*/}"
      run "rm '$entry'"
      ((STAT_rm++)) || true
    else
      is_verbose && info "kept   ${label}/${entry##*/} (→ $cur)"
      ((STAT_kept++)) || true
    fi
  done
}

run_uninstall() {
  local t
  hr
  log "KBAS kit v${KIT_VER} — uninstall meta-skills"
  [[ "$DRY_RUN" == "1" ]] && warn "DRY_RUN=1 — no writes"
  for t in "${TARGETS[@]}"; do
    unlink_skill_root "$(target_dir "$t")" "$t"
  done
  hr
  ok "removed ${STAT_rm} kit link(s) · kept ${STAT_kept} foreign link(s)"
}

print_banner() {
  local source n runtime
  source="$(detect_install_source)"
  n="${#SKILL_NAMES[@]}"
  runtime="$(runtime_line)"

  if [[ "${KBAS_NO_BANNER:-0}" == "1" ]]; then
    hr
    log "KBAS kit v${KIT_VER} — meta-skills install"
    info "package  ${KIT_PKG}@${KIT_VER} · ${source} · ${n} skills · ${runtime}"
    info "kit      ${KBAS_DIR}"
    has_target claude && info "claude   ${CLAUDE_SKILLS_DIR}"
    has_target copilot && info "copilot  ${COPILOT_SKILLS_DIR}"
    [[ "$DRY_RUN" == "1" ]] && warn "DRY_RUN=1 — no writes"
    hr
    return 0
  fi

  printf '\n'
  c_cyan
  cat <<'BANNER'
  ╭──────────────────────────────────────────────────────────╮
  │  ◆ KBAS   Knowledge-base Agent Skills                    │
  │           AI-SDLC meta-skill toolkit                       │
  ╰──────────────────────────────────────────────────────────╯
BANNER
  c_reset
  info "release   v${KIT_VER}  ·  ${KIT_PKG}"
  info "channel   ${source}  ·  ${n} meta-skills  ·  ${runtime}"
  info "kit root  ${KBAS_DIR}"
  has_target claude && info "claude    ${CLAUDE_SKILLS_DIR}"
  has_target copilot && info "copilot   ${COPILOT_SKILLS_DIR}"
  info "docs      ${KIT_HOME}"
  [[ "$DRY_RUN" == "1" ]] && warn "mode      dry-run (no filesystem writes)"
  printf '\n'
}

print_summary() {
  local n elapsed joined
  n="${#SKILL_NAMES[@]}"
  elapsed="${SECONDS:-0}"
  joined="$(printf '%s, ' "${SKILL_NAMES[@]}")"
  joined="${joined%, }"

  is_tty && printf '\n'
  hr

  if [[ "$DRY_RUN" == "1" ]]; then
    warn "dry-run complete — re-run without DRY_RUN=1 to apply"
  elif (( STAT_fail > 0 )); then
    err "install incomplete — ${STAT_fail} blocker(s); fix above and re-run: kbas install"
  else
    ok "KBAS v${KIT_VER} ready — meta-skills linked"
  fi

  info "inventory  ${n} skills per root"
  local line
  for line in "${ROOT_SUMMARY[@]}"; do info "  ${line}"; done
  (( STAT_skip > 0 )) && warn "skipped entries are best-effort; set KBAS_TARGETS=claude to stop managing Copilot"
  info "shared     _kbas-lib · _kbas-persona.md"
  if is_verbose || [[ "$n" -le 8 ]]; then info "slash      /${joined//, / · /}"
  else info "slash      /${joined:0:60}…  (KBAS_VERBOSE=1 for full list)"; fi
  info "elapsed    ${elapsed}s"

  if (( STAT_fail == 0 )); then
    hr
    c_bold; log "Next — run in your project workspace (orchestrator repo root)"; c_reset
    info "  1  Open folder in Cursor, Claude Code, or Copilot Chat"
    info "  2  /aisdlc-guide     route to the right meta-skill"
    info "  3  /kbas-onboard     greenfield or brownfield (Question Bank → agents.config.yaml + KB)"
    info "  4  /kbas-upgrade     when kit ${KIT_VER} > pinned kbas_version in an existing project"
    info "  5  kbas install      after npm update or git pull on this kit"
    hr
    info "package    ${KIT_PKG}@${KIT_VER}"
    info "maintainer ./scripts/kit-sync.sh   (kit clone: pull + install + lint)"
    info "help       ./install.sh --help"
    printf '\n'
  fi
}

main() {
  local mode="install" t
  case "${1:-}" in
    -h|--help|help)
      usage
      exit 0
      ;;
    --uninstall|uninstall) mode="uninstall" ;;
    "") ;;
    *) err "unknown argument: $1"; usage >&2; exit 2 ;;
  esac

  parse_targets
  load_kit_meta

  if [[ "$mode" == "uninstall" ]]; then
    run_uninstall
    exit 0
  fi

  collect_skill_names
  print_banner

  for t in "${TARGETS[@]}"; do
    if target_strict "$t"; then ROOT_STRICT=1; else ROOT_STRICT=0; fi
    case "$t" in
      claude)  sync_skill_root "$CLAUDE_SKILLS_DIR" "Claude" ;;
      copilot) sync_skill_root "$COPILOT_SKILLS_DIR" "Copilot" ;;
    esac
  done

  print_summary
  if (( STAT_fail > 0 )); then
    exit 1
  fi
}

main "$@"
