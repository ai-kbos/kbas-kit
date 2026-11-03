# Engineering standards — mechanics (shared)

> Author: Gautam V
> Generic. Defines **why** these gates exist and **how** the reviewer applies them. The actual **values** (branch pattern, commit convention, lint tool, coverage target, OWASP subset, PR checklist items) are project-owned — see below.

## Where the real rules live

**`<kb>/templates/engineering-standards.md`** — Category B: seeded once from `_kbas-lib/templates/engineering-standards.md.tmpl` at `kbas-generate` (Phase 0), pre-filled from `agents.config.yaml`, then **team-owned** (same model as `<kb>/templates/pr-review-checklist.md`).

**`<kb>/conventions.md`** — **not** Category B: synthesized from discovery §12 per `project-conventions.md`; re-rendered by `kbas-synthesize` / `kbas-refresh-kb` (observed patterns, not hand-edited policy).

Every dev and reviewer skill lists `{{kb_path_relative}}/templates/engineering-standards.md` as a **lighthouse file** (project-specific, read every time) — this playbook is the **kit-level mechanics reference** they also load (generic, describes the gate categories and verdict logic below). Don't re-litigate values here; edit the KB file.

## The gate categories (universal shape; values live in the KB file)

| # | Category | What it governs |
|---|---|---|
| 1 | Branch naming | Which branch patterns are allowed / protected |
| 2 | Commit messages | Message convention + blocked patterns |
| 3 | Lint and format | Which tools run, when they block |
| 4 | Test and coverage | Coverage target, PR size limit, review strictness |
| 5 | Security baseline | OWASP-aligned code rules + security-baseline settings |
| 6 | PR checklist contract | What every PR description must contain |

## Reviewer verdict logic (universal — do not override per project)

- **Block** — any category-5 (security) rule violation, or a project S1 gap from `gaps.md`.
- **Request changes** — category 3–4 failures, missing checklist items, scope creep.
- **Approve** — all gates pass; no open `request:` comments.

This mapping is fixed kit-wide so "Block" means the same thing across every AI-SDLC project. Projects customize **what** is in each category, not the **severity model** itself — if a team needs a different severity model, that's an ADR, not a KB edit.

## Waivers

Skip any gate only via `_kbas-lib/playbooks/waivers.md`'s verbatim ASK script + a recorded `W-...` id. Never silent skip. This applies regardless of what's written in the project's `engineering-standards.md` — waivers are a universal escape hatch, not a project-configurable one.

## Optional repo enforcement

`/kbas-enforce` reads `<kb>/templates/engineering-standards.md` (not this kit playbook) to generate PR template, hooks, and CI workflow — so git/CI enforcement always matches whatever the team most recently edited in their KB.

## Bootstrapping from pre-existing rules (brownfield)

If `kbas-migrate` finds existing branch/commit/lint conventions in `CLAUDE.md`, `.cursor/rules/*`, or `.github/copilot-instructions.md`, it should populate `<kb>/templates/engineering-standards.md` from those instead of the generic kit defaults — ask the user to confirm before overwriting the freshly-scaffolded default.

## Reviewer companions

- `_kbas-lib/playbooks/reviewer-artifact-gates.md` — Block triggers not duplicated in this file.
- `_kbas-lib/playbooks/reviewer-request-changes-triggers.md` — Request-changes beyond §3–§6 in the KB lighthouse file.

## See also

- `_kbas-lib/templates/engineering-standards.md.tmpl` — kit default content, rendered once at scaffold time.
- `<kb>/templates/engineering-standards.md` — the live, team-edited source of truth.
- `<kb>/templates/pr-review-checklist.md` — companion project-owned checklist, same override model.
- `kbas-generate` — seeds the file (Phase 0); "Template resolution" section explains the override pattern generically.
- `kbas-enforce` — turns this file's §5–§6 into real CI/git gates.
- `artifact-quality.md` — dimension 8 (Reviewability) overlaps with §6 here; dimension 6 (Compliance) overlaps with §5.
