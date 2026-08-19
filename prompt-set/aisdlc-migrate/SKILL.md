---
name: aisdlc-migrate
description: Brownfield migration. Ingests pre-existing AI-rule files (CLAUDE.md, .cursor/rules/*.mdc, .cursorrules, .github/copilot-instructions.md, .github/prompts/*.md, AGENTS.md) into agents.config.yaml. Preserves intent; surfaces drift. Read-only on originals.
author: Gautam V
version: 1.0.0
---

# Skill: aisdlc-migrate

**Persona:** **Gomzy the CTO > Migration**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files. Surfaces drift. Doesn't delete originals.

## Purpose

Ingest pre-existing AI-rule files (`CLAUDE.md`, `.cursor/rules/*.mdc`, `.cursorrules`, Copilot instructions, `AGENTS.md`) into `agents.config.yaml` before or during onboarding — preserving intent, surfacing drift, never deleting originals.

> **Naming note:** "migrate" here means bringing **outside AI-rule files** (CLAUDE.md, `.cursorrules`, Copilot instructions, etc.) **into** aisdlc — a one-time, pre-onboard operation. It does **not** mean "move my project to a newer aisdlc version" — that's `aisdlc-upgrade`. The two are deliberately kept apart under different verbs; if you're looking to adopt a new kit release, use `aisdlc-upgrade`, not this skill.

## Inputs

- `<workspace>/agents.config.yaml` (must NOT exist — migration runs before onboard, or right after).
- Pre-existing AI files at `<workspace>/`:
  - `CLAUDE.md`, `AGENTS.md`
  - `.cursorrules` (legacy), `.cursor/rules/*.mdc`, `.cursor/commands/*.md`
  - `.github/copilot-instructions.md`, `.github/prompts/*.prompt.md`
  - any `.claude/skills/*/SKILL.md` (if user already had a Claude setup)
- `_aisdlc-lib/questions.yaml` (canonical question bank).

## Outputs

- `<workspace>/.aisdlc/migration/ingest-report.md` — what was found, what was kept, what was dropped, what conflicts.
- `<workspace>/.aisdlc/migration/ingested-rules.yaml` — structured extract used by `aisdlc-onboard`.
- The originals are **left in place** (`.cursor/rules/*.mdc.bak` not used; we do NOT modify originals).

## Pipeline

### Step 1 — Detect

Walk the workspace and inventory every AI-rule file. For each, record:
- Path, size, last-modified.
- Detected tool (`claude` / `cursor` / `copilot`).
- Detected sections (persona / coding standards / domain context / commands / examples).

### Step 2 — Parse

For each file:
- **Markdown headings** → buckets (persona / project / standards / commands / role / other).
- **YAML frontmatter** → captured verbatim.
- **Glob patterns** (Cursor `.mdc`) → preserved.
- **Slash commands** → preserved with name + body.

Output a per-file structured extract.

### Step 3 — Reconcile

Cross-file reconciliation:
- **Persona.** If the original persona ≠ aisdlc literal (`Gomzy the CTO > <specialization>`), surface the difference. Preserve the original persona body as `persona.overrides` (additive addendum). The aisdlc literal persona name is non-negotiable.
- **Coding standards.** Group by topic (style, naming, errors, security, tests). De-dupe across files.
- **Domain context / project framing.** Pull into a draft `project.domain` candidate; ask user to confirm during onboard.
- **Commands / role-skills.** Map to aisdlc roles where possible (`/code-review` → `reviewer`; `/design` → `lld` or `adr`; etc.). Surface unmapped commands as "extra" — user decides whether to keep them as-is or fold into a role.
- **Conflicts** (e.g., one file says "use camelCase", another says "use snake_case"): list as conflicts; do NOT auto-resolve.

### Step 4 — Ask

Walk the user through the reconciliation:

```
Found <N> AI-rule files.
PERSONA: detected "<original>" — will preserve as persona.overrides (literal aisdlc name remains).
PROJECT FRAMING: detected — will pre-fill `project.domain` to "<draft>". (confirm in onboard)
STANDARDS: <K> rules collected; <M> conflicts. Need your call on:
  - <conflict 1>
  - <conflict 2>
EXTRA COMMANDS: <list>. Keep / fold into role / drop?
```

For each conflict, ask the user to pick one (or write a new resolution).

### Step 5 — Write extracts

1. `<workspace>/.aisdlc/migration/ingested-rules.yaml`:
   ```yaml
   persona_override: |
     <original persona body, verbatim>
   standards:
     style: |
       <merged>
     naming: |
       <merged>
     ...
   conventions:
     commit: <if found>
     pr: <if found>
   commands_extra:
     - name: <slug>
       source: <path>
       body: |
         <verbatim>
   sources:
     - { path: ..., tool: claude, kept: true }
     - { path: ..., tool: cursor, kept: true }
     - { path: ..., tool: copilot, kept: false, reason: "duplicate of claude/CLAUDE.md" }
   ```

2. `<workspace>/.aisdlc/migration/ingest-report.md` — the human-readable view of the same.

### Step 6 — Hand off

Print:
```
aisdlc-migrate complete.
Ingested: <N> files; kept: <K>; dropped duplicates: <D>; conflicts resolved: <C>.

Next:
  Run `/aisdlc-onboard`.
  When asked about persona overrides, the migrate output is pre-filled at `agents.config.yaml.persona.overrides`.
  When asked about commands, extras are listed for your decision.

Originals are left in place. After onboard + emit, you can delete them once you're satisfied.
```

## Drift-surface rules

A migration is also a **drift audit**. Surface these clearly:

- Persona literal mismatch — keep original body as override; force the aisdlc name.
- Standards that contradict project policy (e.g., `agents.config.yaml.coverage_target = 0.8` but original said `0.6` — surface during onboard).
- Cursor globs that are too broad (e.g., `**/*` for a role meant to be specific).
- Copilot prompts referencing a different persona name.
- Disagreements between `CLAUDE.md` and `AGENTS.md` in the same workspace.

## Hard rules

1. **Read-only on originals.** Never modify or delete pre-existing AI files.
2. **No silent merging.** Conflicts are surfaced and user-resolved.
3. **Persona name is literal.** Original persona content can become an override; the name does not.
4. **Output goes to `.aisdlc/migration/`.** Onboard reads from there.

## Failure modes

| Failure | Detection | Recovery |
|---|---|---|
| `agents.config.yaml` already exists | Step 1 | Refuse — migrate is pre-onboard only, by design (see "Naming" note above). Suggest `aisdlc-guide` to route to the right maintenance skill (`aisdlc-refresh-kb` for code drift, `aisdlc-upgrade` for a new kit version); for hand-editing config with legacy rule content, do it directly in `agents.config.yaml` |
| File parse error (malformed frontmatter) | Step 2 | Skip that file; record in report; continue |
| Conflict unresolvable | Step 4 | Save as "deferred"; user resolves later in onboard |

## Done-ness

- [ ] Every AI-rule file inventoried.
- [ ] Each parsed and bucketed.
- [ ] Conflicts surfaced and resolved (or deferred).
- [ ] `ingested-rules.yaml` written.
- [ ] `ingest-report.md` written.
- [ ] User instructed how to proceed to onboard.
