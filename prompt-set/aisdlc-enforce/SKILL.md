---
name: aisdlc-enforce
description: Opt-in. Sets up repo enforcement artifacts from the KB's engineering-standards.md — PR template, CODEOWNERS, pre-commit/commit-msg hooks, CI workflow. Dry-run by default. Run after aisdlc-onboard when the team wants git/CI to block non-compliant changes.
author: Gautam V
version: 1.1.0
---

# Skill: aisdlc-enforce

**Persona:** **Gomzy the CTO > Enforcement Setup**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files.

**Purpose:** Emit real enforcement files so direct git/PR flows block the same rules the AI skills enforce.

**Recommendation:** Run only after `/aisdlc-onboard` completes. Review the dry-run plan with your tech lead before applying.

## Prerequisites

- `<workspace>/agents.config.yaml` exists (onboarded project).
- `<kb>/templates/pr-review-checklist.md` exists.
- `<kb>/templates/engineering-standards.md` exists (the team-owned rulebook — this, not the kit playbook, is the content source).

## Inputs

- `agents.config.yaml` — conventions, coverage_target, branching_model, compliance.
- `<kb>/templates/engineering-standards.md` — the actual branch naming, commits, OWASP gates, PR checklist values for this project. `_aisdlc-lib/playbooks/engineering-standards.md` is consulted only for the generic verdict-mapping mechanics, never for values.

## Outputs (per dry-run plan)

| File | Purpose |
|---|---|
| `.github/pull_request_template.md` | PR checklist + LLD/ADR links |
| `.github/CODEOWNERS` | required reviewers (from project answers or ASK) |
| `.github/workflows/aisdlc-enforce.yml` | lint, test, coverage gates on PR |
| `.pre-commit-config.yaml` | lint + format hooks |
| `.githooks/commit-msg` | Conventional Commits check |
| `.githooks/pre-push` | branch naming check |

## Pipeline

### Step 1 — Detect

1. Refuse if `agents.config.yaml` missing → run `/aisdlc-onboard` first.
2. Refuse if `<kb>/templates/engineering-standards.md` missing → run `/aisdlc-generate` first (it seeds the KB, Phase 0, if not already present).
3. Read `conventions.*`, `skills.roles`, `project.name`, and `<kb>/templates/engineering-standards.md` (the actual rule content).
4. Detect existing enforcement files; mark CREATE / UPDATE / SKIP.

### Step 2 — Ask

1. Which gates to enable? (lint, test, coverage, commit-msg, branch-name) — default: all.
2. CODEOWNERS paths — ASK if not inferable from repo layout.
3. CI provider — default GitHub Actions; ASK if GitLab/Jenkins.

### Step 3 — Dry-run plan

Show every file path + one-line purpose. Ask: **"Apply enforcement setup? (y/n)"**

### Step 4 — Apply

Write files from templates inline in this skill (no improvisation). Point PR template at `<kb>/templates/pr-review-checklist.md`.

### Step 5 — Summary

```
Enforcement setup complete.
PR template : .github/pull_request_template.md
CI workflow : .github/workflows/aisdlc-enforce.yml
Hooks       : .pre-commit-config.yaml (+ optional .githooks/)

Next: git config core.hooksPath .githooks  (if using githooks/)
      pre-commit install                     (if using pre-commit)
```

## Hard rules

1. **Dry-run first.** Never write without confirm.
2. **Do not overwrite** existing CI/workflows without diff-and-confirm.
3. **Standards come from `<kb>/templates/engineering-standards.md`.** Do not invent new rules here; if it disagrees with the kit playbook, the KB file wins.
4. **Not auto-chained** from onboard — explicit opt-in only.

## When NOT to use

- Project not yet onboarded.
- Team wants prompt-side enforcement only (reviewer skill is enough).

## Done-ness

- [ ] Dry-run plan shown and confirmed.
- [ ] PR template references numbered artifact ids.
- [ ] CI runs lint + tests + coverage threshold from config.
- [ ] User told how to activate hooks.
