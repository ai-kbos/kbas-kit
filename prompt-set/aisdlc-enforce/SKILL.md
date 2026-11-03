---
name: aisdlc-enforce
description: Opt-in. Sets up repo enforcement artifacts from the KB's engineering-standards.md — PR template, CODEOWNERS, pre-commit/commit-msg hooks, CI workflow including scope-floor LLD/ADR linkage gate and optional post-deploy watch. Dry-run by default. Run after aisdlc-onboard when the team wants git/CI to block non-compliant changes.
author: Gautam V
version: 1.3.0
---

# Skill: aisdlc-enforce

**Persona:** **Gomzy the CTO > Enforcement Setup**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files.

## Purpose

Emit real enforcement files so direct git/PR flows block the same rules the AI skills enforce — including the **scope floor** (trivial/hotfix bypass; over-floor PRs must link `LLD-NNNN` / `ADR-NNNN`) and an optional **post-deploy watch** (signal poll after deploy).

**Recommendation:** Run only after `/aisdlc-onboard` completes. Review the dry-run plan with your tech lead before applying.

## Prerequisites

- `<workspace>/agents.config.yaml` exists (onboarded project).
- `<kb>/templates/pr-review-checklist.md` exists.
- `<kb>/templates/engineering-standards.md` exists (the team-owned rulebook — this, not the kit playbook, is the content source).

## Inputs

- `agents.config.yaml` — conventions (incl. `conventions.scope_floor.*`), `release.post_deploy_watch.*`, coverage_target, branching_model, compliance.
- `<kb>/templates/engineering-standards.md` — the actual branch naming, commits, OWASP gates, PR checklist values for this project. `_aisdlc-lib/playbooks/engineering-standards.md` is consulted only for the generic verdict-mapping mechanics, never for values.
- `_aisdlc-lib/playbooks/scope-floor.md` — objective floor mirrored by the CI linkage gate.

## Outputs (per dry-run plan)

| File | Purpose |
|---|---|
| `.github/pull_request_template.md` | PR checklist + LLD/ADR links |
| `.github/CODEOWNERS` | required reviewers (from project answers or ASK) |
| `.github/workflows/aisdlc-enforce.yml` | lint, test, coverage + **scope-floor artifact-link gate** on PR |
| `.github/workflows/aisdlc-post-deploy-watch.yml` | optional post-deploy error-rate/latency watch (when `post-deploy-watch` enabled) |
| `.pre-commit-config.yaml` | lint + format hooks |
| `.githooks/commit-msg` | Conventional Commits check |
| `.githooks/pre-push` | branch naming check |

## Pipeline

### Step 1 — Detect

1. Refuse if `agents.config.yaml` missing → run `/aisdlc-onboard` first.
2. Refuse if `<kb>/templates/engineering-standards.md` missing → run `/aisdlc-generate` first (it seeds the KB, Phase 0, if not already present).
3. Read `conventions.*` (incl. `scope_floor`), `release.post_deploy_watch`, `skills.roles`, `project.name`, and `<kb>/templates/engineering-standards.md` (the actual rule content).
4. Detect existing enforcement files; mark CREATE / UPDATE / SKIP.

### Step 2 — Ask

1. Which gates to enable? (lint, test, coverage, commit-msg, branch-name, **scope-floor-link**, **post-deploy-watch**) — default: all except `post-deploy-watch`. `scope-floor-link` is skipped automatically when `conventions.scope_floor.enabled: false`. `post-deploy-watch` defaults **off**; only offer when `observability.metrics` or `observability.errors_platform` is set — otherwise warn that a `signal_source` must be configured first.
2. CODEOWNERS paths — ASK if not inferable from repo layout.
3. CI provider — default GitHub Actions; ASK if GitLab/Jenkins.
4. If `post-deploy-watch` chosen: confirm `release.post_deploy_watch.signal_source`, `window_minutes` (default 30), `error_rate_threshold_pct` (default 5).

### Step 3 — Dry-run plan

Show every file path + one-line purpose. Ask: **"Apply enforcement setup? (y/n)"**

### Step 4 — Apply

Write files from templates inline in this skill (no improvisation). Point PR template at `<kb>/templates/pr-review-checklist.md`.

#### Scope-floor CI gate (when `scope-floor-link` enabled)

Embed a job in `.github/workflows/aisdlc-enforce.yml` that runs on `pull_request` and:

1. Reads thresholds from `agents.config.yaml`:
   - `conventions.scope_floor.max_files` (default `1`)
   - `conventions.scope_floor.max_loc` (default `25`)
2. Computes PR diff size (`git diff --stat` vs base): files changed + lines changed.
3. Checks PR labels for `trivial` or `hotfix`.
4. Scans PR body for an `LLD-\d+` or `ADR-\d+` reference.

**Decision table** (must match `scope-floor.md` CI embodiment):

| Condition | Result |
|---|---|
| Label `trivial` or `hotfix` **and** diff ≤ `max_files` **and** ≤ `max_loc` | **PASS** — LLD/ADR link not required (below-floor bypass) |
| Label `trivial`/`hotfix` but diff **exceeds** floor | **FAIL** — label misuse; remove label or shrink diff |
| Diff exceeds floor **and** no `LLD-NNNN`/`ADR-NNNN` in body | **FAIL** — over-floor change needs an artifact link |
| Diff within floor, no special label | **PASS** — small change; link optional (prompt-side floor still applies in skills) |
| Diff exceeds floor **and** link present | **PASS** |

Inline shell sketch (adapt to the project's checkout; do not invent thresholds — read from config):

```bash
# Pseudocode embedded in aisdlc-enforce.yml — values from agents.config.yaml
MAX_FILES=$(yq '.conventions.scope_floor.max_files // 1' agents.config.yaml)
MAX_LOC=$(yq '.conventions.scope_floor.max_loc // 25' agents.config.yaml)
ENABLED=$(yq '.conventions.scope_floor.enabled // true' agents.config.yaml)
[ "$ENABLED" = "false" ] && exit 0

FILES=$(gh pr view "$PR" --json files --jq '.files | length')
LOC=$(gh pr view "$PR" --json additions,deletions --jq '.additions + .deletions')
LABELS=$(gh pr view "$PR" --json labels --jq '[.labels[].name] | join(",")')
BODY=$(gh pr view "$PR" --json body --jq '.body')

HAS_BYPASS=$(echo "$LABELS" | grep -E '(^|,)(trivial|hotfix)(,|$)' || true)
HAS_LINK=$(echo "$BODY" | grep -E 'LLD-[0-9]+|ADR-[0-9]+' || true)
OVER_FLOOR=$([ "$FILES" -gt "$MAX_FILES" ] || [ "$LOC" -gt "$MAX_LOC" ] && echo yes || echo no)

if [ -n "$HAS_BYPASS" ] && [ "$OVER_FLOOR" = "yes" ]; then
  echo "FAIL: trivial/hotfix label but diff exceeds scope_floor ($FILES files, $LOC LOC > $MAX_FILES/$MAX_LOC)"
  exit 1
fi
if [ -n "$HAS_BYPASS" ]; then
  echo "PASS: below-floor bypass (trivial/hotfix)"
  exit 0
fi
if [ "$OVER_FLOOR" = "yes" ] && [ -z "$HAS_LINK" ]; then
  echo "FAIL: over-floor PR missing LLD-NNNN / ADR-NNNN link in description"
  exit 1
fi
echo "PASS"
```

PR template must include a checkbox / reminder:

```
- [ ] Links `LLD-NNNN` or `ADR-NNNN` (required unless labeled `trivial`/`hotfix` and within scope_floor)
```

#### Post-deploy watch (when `post-deploy-watch` enabled)

Emit `.github/workflows/aisdlc-post-deploy-watch.yml` that runs on `deployment_status` success (or `workflow_run` after the project's deploy workflow — ASK which trigger fits) and:

1. Reads from `agents.config.yaml`:
   - `release.post_deploy_watch.enabled` (must be true)
   - `release.post_deploy_watch.window_minutes` (default `30`)
   - `release.post_deploy_watch.error_rate_threshold_pct` (default `5`)
   - `release.post_deploy_watch.signal_source` (required — monitor id / query / alarm ARN)
2. Polls `signal_source` on an interval (e.g. every 2–5 minutes) for `window_minutes`.
3. Compares observed error rate (or latency p95 if that is what `signal_source` exposes) to the threshold.
4. On regression: comment on the deploying PR (or open an issue) and optionally notify `ownership.teams[].slack` for the owning service — **never auto-rollback** without an explicit team-owned runbook step.

**Decision table:**

| Condition | Result |
|---|---|
| `enabled: false` or gate not selected | **SKIP** — do not emit workflow |
| `signal_source` empty | **ASK / FAIL setup** — refuse to emit a hollow workflow |
| Within window, signal ≤ threshold | **PASS** — log ok; exit 0 |
| Within window, signal > threshold | **FLAG** — PR comment + optional Slack; exit 1 so the watch job is red (rollback remains a human/runbook decision) |
| Signal API unreachable | **WARN** — do not false-positive as a regression; exit 0 with warning annotation |

Inline sketch (adapt to the project's observability API — do not invent vendor SDKs):

```bash
# Pseudocode embedded in aisdlc-post-deploy-watch.yml — values from agents.config.yaml
ENABLED=$(yq '.release.post_deploy_watch.enabled // false' agents.config.yaml)
[ "$ENABLED" = "true" ] || exit 0
WINDOW=$(yq '.release.post_deploy_watch.window_minutes // 30' agents.config.yaml)
THRESH=$(yq '.release.post_deploy_watch.error_rate_threshold_pct // 5' agents.config.yaml)
SOURCE=$(yq -r '.release.post_deploy_watch.signal_source // ""' agents.config.yaml)
[ -n "$SOURCE" ] || { echo "FAIL: signal_source unset"; exit 1; }

# Poll SOURCE for WINDOW minutes; set RATE to observed error-rate %
# ... project-specific fetch using observability credentials already in CI ...

if awk "BEGIN{exit !($RATE > $THRESH)}"; then
  echo "FLAG: post-deploy error rate ${RATE}% > ${THRESH}%"
  # gh pr comment / slack webhook via ownership.teams[].slack — no auto-rollback
  exit 1
fi
echo "PASS: within threshold for ${WINDOW}m"
```

Set `release.post_deploy_watch.enabled: true` in `agents.config.yaml` when emitting this workflow so skill and CI agree.

### Step 5 — Summary

```
Enforcement setup complete.
PR template : .github/pull_request_template.md
CI workflow : .github/workflows/aisdlc-enforce.yml
  gates     : lint, test, coverage, scope-floor-link=<on|off>
Post-deploy : .github/workflows/aisdlc-post-deploy-watch.yml  (watch=<on|off>)
Hooks       : .pre-commit-config.yaml (+ optional .githooks/)
scope_floor : enabled=<bool> max_files=<n> max_loc=<n>
post_deploy_watch: enabled=<bool> window=<m> threshold=<pct>

Next: git config core.hooksPath .githooks  (if using githooks/)
      pre-commit install                     (if using pre-commit)
```

## Hard rules

1. **Dry-run first.** Never write without confirm.
2. **Do not overwrite** existing CI/workflows without diff-and-confirm.
3. **Standards come from `<kb>/templates/engineering-standards.md`.** Do not invent new rules here; if it disagrees with the kit playbook, the KB file wins.
4. **Scope-floor thresholds come from `agents.config.yaml.conventions.scope_floor`.** CI and prompt-side skills must agree — never hardcode different numbers in the workflow.
5. **Post-deploy watch never auto-rollbacks.** Flag only; rollback is human/runbook.
6. **Not auto-chained** from onboard — explicit opt-in only.

## When NOT to use

- Project not yet onboarded.
- Team wants prompt-side enforcement only (reviewer skill is enough).

## Done-ness

- [ ] Dry-run plan shown and confirmed.
- [ ] PR template references numbered artifact ids + scope-floor bypass note.
- [ ] CI runs lint + tests + coverage threshold from config.
- [ ] CI scope-floor-link gate present when enabled (trivial/hotfix bypass; over-floor requires LLD/ADR).
- [ ] Post-deploy watch workflow present only when enabled + `signal_source` set.
- [ ] User told how to activate hooks.
