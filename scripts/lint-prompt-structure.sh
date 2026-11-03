#!/usr/bin/env bash
# Lint prompt-set/*/SKILL.md (ORBIT) and lib/role-skills/*.md.tmpl (SPARK)
# against lib/playbooks/prompt-structure.md. See that file for the spec.
#
# Usage: ./scripts/lint-prompt-structure.sh
# Exit 0 = clean. Exit 1 = violations printed below.

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FAIL=0

fail() {
  echo "FAIL  : $1"
  FAIL=1
}

ok() {
  :
}

# ---- Level 1: ORBIT — prompt-set/*/SKILL.md ----
for f in "$ROOT"/prompt-set/*/SKILL.md; do
  name="$(basename "$(dirname "$f")")"

  grep -q '^\*\*Persona:\*\*' "$f" || fail "$name: missing Persona line"
  grep -qE 'Asks first\. No fluff\.' "$f" || fail "$name: missing persona_traits line"
  grep -q '^## Purpose' "$f" || fail "$name: missing ## Purpose (Objective)"
  grep -q '^## Inputs' "$f" || fail "$name: missing ## Inputs (Reads)"
  grep -qE '^## (Outputs|Outputs \(|Prerequisites)' "$f" || fail "$name: missing ## Outputs (Items out)"
  grep -q '^## Pipeline' "$f" || fail "$name: missing ## Pipeline (Build)"
  grep -q '^## Hard rules' "$f" || fail "$name: missing ## Hard rules (Terms)"

  # Anti-pattern: literal {{persona_name}} leaked outside of documentation/refusal-check prose.
  # kbas-generate documents the guard itself, so it legitimately names the placeholder.
  if [[ "$name" != "kbas-generate" ]]; then
    grep -q '{{persona_name}}' "$f" && fail "$name: literal {{persona_name}} placeholder leaked into a meta-skill"
  fi
done

# ---- Level 2: SPARK — lib/role-skills/*.md.tmpl ----
ACTING_ROLES="bedev fedev fsdev devops security data agentdev"

for f in "$ROOT"/lib/role-skills/*.md.tmpl; do
  base="$(basename "$f" .md.tmpl)"
  case "$base" in
    _*) continue ;;  # partials, not full role skills
  esac

  grep -q '^\*\*Persona:\*\*' "$f" || fail "$base: missing Persona line (Style)"
  grep -q '{{persona_traits}}' "$f" || fail "$base: missing {{persona_traits}} (Style)"
  grep -qE '^## (Playbooks|Lighthouse files)' "$f" || fail "$base: missing Playbooks/Lighthouse section (Project context)"

  # Keep-honest (K): "## Hard rules" is the default; reviewer's "## Hard blocks" is the
  # documented role-specific variant (see prompt-structure.md). security.md.tmpl embeds
  # rules per-topic (Authentication/Authorization/Secrets/…) instead of one list — accepted
  # as long as Definition of done still closes the file.
  case "$base" in
    reviewer) grep -q '^## Hard blocks' "$f" || fail "$base: missing ## Hard blocks (Keep honest variant)" ;;
    security) : ;;
    *) grep -q '^## Hard rules' "$f" || fail "$base: missing ## Hard rules (Keep honest)" ;;
  esac
  grep -qE '^## Definition of done|^## Done-ness' "$f" || fail "$base: missing Definition of done (Keep honest)"

  grep -q '{{persona_name}}' "$f" && fail "$base: literal {{persona_name}} placeholder leaked into a role template"

  for role in $ACTING_ROLES; do
    if [[ "$base" == "$role" ]]; then
      grep -qE '{{focus_ref}}|{{implement_stages_workflow}}' "$f" || fail "$base: acting role missing FOCUS hook ({{focus_ref}} or {{implement_stages_workflow}}) in Workflow"
    fi
  done
done

echo ""
if [[ "$FAIL" -eq 0 ]]; then
  echo "prompt-structure lint: clean."
else
  echo "prompt-structure lint: violations found — see lib/playbooks/prompt-structure.md."
fi
exit "$FAIL"
