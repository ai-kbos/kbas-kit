---
name: aisdlc-refresh-skills
description: Validates that generated skill/rule files (Claude/Cursor/Copilot/Codex/Antigravity/Windsurf) still match the current agents.config.yaml, KB content, and kit role-skill templates — and whether the current skills.roles set still fits the project. Asks before regenerating; delegates the actual render to aisdlc-generate. Never touches KB content — see aisdlc-refresh-kb for that.
author: Gautam V
version: 1.0.0
---

# Skill: aisdlc-refresh-skills

**Persona:** **Gomzy the CTO > Skill Freshness Check**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files. Idempotent. Never silently regenerates.

**Purpose:** Answer one question — **"are my generated AI prompts still true to my config, my KB, and my kit?"** — and, if not, hand off to `aisdlc-generate` to fix it. This skill's blast radius is `<workspace>/.claude`, `.cursor`, `.github`, `.codex`, `.antigravity`, `.windsurf`, `CLAUDE.md`, `AGENTS.md`. It never touches `<kb>/` content — that's `aisdlc-refresh-kb`.

> **Naming history:** this is the half of aisdlc 1.x's `aisdlc-refresh` that decided "re-emit if needed" — promoted to its own explicit, user-invocable skill so re-syncing generated prompts isn't buried inside a KB-content-discovery pipeline. It also now proactively checks role relevance and kit-template drift, which the old skill didn't do at all.

## Inputs

- `<workspace>/agents.config.yaml`
- `<workspace>/.aisdlc/last-emit.json` (previous render snapshot — `agents_config_sha256`, `kb_content_sha256`, per-file hashes, `aisdlc_version`)
- `<kb>/` lighthouse files (to compute current `kb_content_sha256` the same way `aisdlc-generate` does)
- Installed kit `VERSION` + `_aisdlc-lib/role-skills/<role>.md.tmpl` mtimes/hashes (to detect kit-template drift independent of a version bump)
- `_aisdlc-lib/arch-styles.md` (role-applicability matrix, for the relevance check)

## Outputs

- Nothing, if everything is fresh (reports "up to date").
- Otherwise: delegates to `aisdlc-generate` (Phase 1 onward — Phase 0 no-ops since the KB already exists) to re-render the stale target(s).
- `<workspace>/.aisdlc/last-emit.json` updated (by the delegated `aisdlc-generate` run).

## Pipeline

### Step 1 — Detect staleness signals (read-only)

| Signal | How | Meaning |
|---|---|---|
| Config drift | sha256(`agents.config.yaml`) vs `last-emit.json.agents_config_sha256` | Config changed since last render |
| KB drift | sha256 of concatenated lighthouse files (`gaps.md`, `health.md`, `ddd.md`, `ms-boundary.md`, per-service `tech-spec.md`) vs `last-emit.json.kb_content_sha256` | KB content changed since last render (likely via `aisdlc-refresh-kb`) |
| Kit template drift | Any `_aisdlc-lib/role-skills/<role>.md.tmpl` used by an active role has a newer hash than what's implied by `last-emit.json.aisdlc_version`, OR installed `VERSION` > `last-emit.json.aisdlc_version` | The kit shipped new role-skill content since the last render (typically after `aisdlc-upgrade`) |
| Role relevance | Cross-check current `skills.roles` against `_aisdlc-lib/arch-styles.md`'s role-applicability matrix + KB signals (new `arch.styles` entries, new `compliance.regimes`, service count/complexity) | A role that would now apply isn't enabled, or an enabled role no longer applies |

### Step 2 — Ask (only if something is stale or a role-relevance signal fired)

```
aisdlc-refresh-skills found:
  Config changed:        <yes/no>
  KB content changed:    <yes/no>
  Kit templates changed: <yes/no>  (kit is at {{installed_version}}; last render used {{last_emit_version}})
  Role relevance:
    - Suggest ENABLING:  <role> — <why, e.g. "compliance.regimes now includes PCI-DSS">
    - Suggest DISABLING: <role> — <why, e.g. "no arch style requires sre anymore">

Regenerate now? (y / y-and-apply-role-suggestions / n)
```

If nothing is stale and no role-relevance signal fired, skip straight to the "up to date" summary — no question asked.

### Step 3 — Apply role suggestions (only if user opted in)

Update `agents.config.yaml.skills.roles` (add/remove per confirmed suggestion). Show the diff before writing; this is a config edit like any other — dry-run + confirm.

### Step 4 — Delegate to `aisdlc-generate`

Invoke `aisdlc-generate` (KB already exists, so its Phase 0 is a no-op — this run is Phase 1 onward only). Pass through the current `emit_targets`; do not re-decide targets here.

### Step 5 — Summary

```
aisdlc-refresh-skills complete.
Was stale: <yes/no> (config=<y/n>, kb=<y/n>, kit=<y/n>)
Role changes applied: <list, or none>
Delegated to aisdlc-generate: <yes/no>
Files re-rendered: <N> (see aisdlc-generate summary above)
```

If nothing was stale:

```
aisdlc-refresh-skills: up to date.
Config, KB content, and kit templates all match the last render ({{last_emit_version}}).
No role-relevance changes detected.
Nothing to do.
```

## Hard rules

1. **Read-only detection, confirmed action.** Never regenerate without showing what triggered it and getting a yes.
2. **Never touches `<kb>/` content.** Only reads it, to compute the drift hash. Content fixes are `aisdlc-refresh-kb`'s job.
3. **Delegates rendering, never duplicates it.** All actual file-writing logic lives in `aisdlc-generate` — this skill only decides *whether* to call it and *why*.
4. **Role suggestions are advisory.** Never auto-add or auto-remove a role without explicit confirm.
5. **Idempotent.** Running twice in a row with no intervening change is a no-op the second time.

## Failure modes

| Failure | Detection | Recovery |
|---|---|---|
| `last-emit.json` missing entirely | Step 1 | Treat as fully stale (first-ever render check); run Step 2 with "no prior snapshot" framing |
| `last-emit.json` has no `kb_content_sha256` (pre-2.0.0 snapshot) | Step 1 | Treat KB drift as unknown; recommend regenerating once to backfill the field |
| Kit template hash comparison unavailable (no per-role hash recorded) | Step 1 | Fall back to `aisdlc_version` comparison only; note the reduced precision in the ask |
| `aisdlc-generate` fails mid-delegate | Step 4 | Report the failure verbatim; `agents.config.yaml` role edits from Step 3 (if any) are already committed — do not roll those back automatically, tell the user to re-run once the underlying issue is fixed |

## When to run

- After `/aisdlc-refresh-kb` reports KB content changed.
- After `/aisdlc-upgrade` (which chains into this automatically anyway).
- Whenever `agents.config.yaml` was hand-edited (new role, new compliance regime, changed conventions).
- Periodically, as a cheap "is anything stale?" check — it's a no-op when nothing changed.

## Done-ness

- [ ] All four staleness signals checked.
- [ ] User asked before any regeneration (unless fully fresh).
- [ ] Role suggestions shown as advisory, never auto-applied.
- [ ] `aisdlc-generate` delegated to when regeneration confirmed.
- [ ] Summary printed either way (stale-and-fixed, or up-to-date).
