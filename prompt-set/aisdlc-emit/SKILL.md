---
name: aisdlc-emit
description: Multi-tool emitter. Renders the same canonical content for Claude Code, Cursor, and GitHub Copilot per agents.config.yaml.emit_targets. Conflict-aware; hand-edit-safe; idempotent. Updates AGENTS.md and CLAUDE.md.
author: Gautam V
version: 1.0.0
---

# Skill: aisdlc-emit

**Persona:** **Gomzy the CTO > Multi-Tool Emission**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files.

**Purpose:** Render canonical content to the project's chosen AI tool(s). One Claude render; other targets mirror or adapt.

**Recommendation:** Most projects emit **one** target. Re-run only when `agents.config.yaml` or KB content changes.

## Inputs

- `<workspace>/agents.config.yaml`
- All role templates (`_aisdlc-lib/role-skills/<role>.md.tmpl`) + the `_output-contract.md` partial
- All emitter specs (`_aisdlc-lib/emitters/{claude,cursor,copilot,codex,antigravity,windsurf}.md`)
- `<kb>/` content (for placeholder resolution)
- `<workspace>/.aisdlc/last-emit.json` (previous snapshot, if any)

## Outputs (per `agents.config.yaml.emit_targets`)

### Claude Code (`emit_targets ⊇ claude`)

- `<workspace>/CLAUDE.md` — workspace-level orientation file.
- `<workspace>/.claude/skills/<role>/SKILL.md` per role (delegates to `aisdlc-scaffold-skills`).
- (Optional, if `emit.claude.also_user_level == true`) ensures `~/.claude/skills/aisdlc-*` symlinks exist via `install.sh`.

### Cursor (`emit_targets ⊇ cursor`)

- `<workspace>/.cursor/rules/00-aisdlc-base.mdc` — always-on persona + project framing.
- `<workspace>/.cursor/rules/10-<role>.mdc` per role — auto-attached by glob to relevant files.
- `<workspace>/.cursor/commands/<role>.md` per role — slash-command palette entries.
- `<workspace>/AGENTS.md` (workspace-rooted) — superset of CLAUDE.md, recognized by Cursor too.

### GitHub Copilot (`emit_targets ⊇ copilot`)

- `<workspace>/.github/copilot-instructions.md` — global per-repo instructions.
- `<workspace>/.github/prompts/<role>.prompt.md` per role.

### AGENTS.md / `.agents` (`emit_targets ⊇ agents_md`)

- `<workspace>/AGENTS.md` — the tool-neutral orientation file (shared by Cursor, Codex, Antigravity, Windsurf).
- If `<workspace>/.agents/skills/` is in use, mirror the Claude render into it (same pure-mirror rule as Codex). One render, multiple sinks — no hand-syncing.

### Codex CLI (`emit_targets ⊇ codex`)

- `<workspace>/AGENTS.md` (shared).
- `<workspace>/.codex/skills/<role>/SKILL.md` per role — **byte-identical mirror** of the Claude render. See `_aisdlc-lib/emitters/codex.md`.

### Google Antigravity (`emit_targets ⊇ antigravity`)

- `<workspace>/AGENTS.md` (shared).
- `<workspace>/.antigravity/rules/00-base.md` + `10-<role>.md` per role. See `_aisdlc-lib/emitters/antigravity.md`.

### Windsurf (`emit_targets ⊇ windsurf`)

- `<workspace>/AGENTS.md` (shared).
- `<workspace>/.windsurf/rules/00-base.md` + `10-<role>.md` per role (with `trigger:` frontmatter). See `_aisdlc-lib/emitters/windsurf.md`.

> **Single render, multiple sinks.** Claude is the canonical render. `codex` and `.agents` mirror it byte-for-byte. `antigravity` / `windsurf` reuse the same body under their own wrapper/frontmatter. `AGENTS.md` is shared by every non-Claude target — emit it once. This is the fix for the prior hand-synced `.claude` / `.agents` / `.codex` drift.

## Pipeline

### Step 1 — Determine emit set

For each target in `agents.config.yaml.emit_targets`:
- Read its emitter spec (`_aisdlc-lib/emitters/<target>.md`). `agents_md` has no dedicated spec — it emits the shared `AGENTS.md` (Step 5) plus an optional `.agents/skills` mirror of the Claude render.
- Compute the file list (per spec).
- Compute the role list (intersection of `skills.roles` and target's role-applicability).
- Mark each target's render mode: **render** (claude, cursor, copilot, antigravity, windsurf) or **mirror** (codex, `.agents`) of the canonical Claude render. Mirror targets are pure copies — never re-rendered.
- Emit the shared `AGENTS.md` exactly once if any of {cursor, agents_md, codex, antigravity, windsurf} is selected.

### Step 2 — Render content (single source)

Each role's *content* is rendered once (by `aisdlc-scaffold-skills`) and **adapted** per emitter:

| Aspect | Claude | Cursor | Copilot |
|---|---|---|---|
| File location | `.claude/skills/<role>/SKILL.md` | `.cursor/rules/10-<role>.mdc` + `.cursor/commands/<role>.md` | `.github/prompts/<role>.prompt.md` |
| Frontmatter | YAML with `name`, `description`, `author`, `version` | YAML with `description`, `globs`, `alwaysApply` | YAML with `mode`, `description` |
| Body | full role template | role template (rules variant: trimmed; command variant: full) | full role template |
| Persona reference | inline literal | inline literal | inline literal |
| Trigger | `/skill <role>` | auto-attach via globs OR `/<role>` | `/<role>` |

See `_aisdlc-lib/emitters/<target>.md` for exact transformation rules.

### Step 3 — Conflict policy per file

For every output file, check:

1. **File does not exist** → safe to write.
2. **File exists, sha256 matches `last-emit.json`** → safe to overwrite (aisdlc-managed; unchanged by humans).
3. **File exists, sha256 differs from `last-emit.json`** → hand-edited:
   a. Save current content to `<workspace>/.aisdlc/manual-edits/<file-flat-path>-<timestamp>`.
   b. Show diff between current and would-be-emitted.
   c. Ask:
      - **Overwrite** (manual diff archived).
      - **Skip** (keep manual; aisdlc no longer manages this file until re-aligned).
      - **Save as `.next`** (write the new content to `<file>.next`; leave manual in place).
      - **Abort emit run.**
4. **File exists, no `last-emit.json` entry (first-time-emit conflict)** → treat as case 3.

### Step 4 — Frontmatter rules per emitter

#### Claude `SKILL.md`

```yaml
---
name: <role>
description: <one-liner from role template>
author: Gautam V
version: 1.0.0
---
```

#### Cursor rules `.mdc`

```yaml
---
description: <role one-liner>
globs:
  - <role-specific globs from emitter spec>
alwaysApply: <true for 00-aisdlc-base; false otherwise>
---
```

Globs come from `agents.config.yaml.emit.cursor.globs.<role>` if set; else from `_aisdlc-lib/emitters/cursor.md` defaults.

#### Cursor commands `.md`

No frontmatter. First line is `# /<role> — <one-liner>`.

#### Copilot prompts `.prompt.md`

```yaml
---
mode: agent
description: <role one-liner>
---
```

#### Copilot global `copilot-instructions.md`

No frontmatter; just a Markdown header `# <project_name> — Copilot instructions`.

### Step 5 — Render `CLAUDE.md` and `AGENTS.md`

`AGENTS.md` is the canonical workspace orientation file (Cursor reads this; Claude reads `CLAUDE.md`). `CLAUDE.md` is a near-copy of `AGENTS.md` with Claude-specific tweaks.

Both contain:
- Persona statement.
- Project name + domain + arch styles.
- KB path (relative).
- Stack quick-glance.
- Compliance regimes in scope.
- A directory of skills with one-liners and `/role` invocation.
- "How to use this workspace with AI" pointer.

### Step 6 — Escaping rules

When inlining KB content (gap rows, anti-pattern detail, etc.):

- Escape Markdown table pipes (`|` → `\|`) inside table cells.
- Backtick-wrap any inlined `path/to/file.ext`.
- For multi-line cell content, use a `<br>`-separated line OR a footnote reference; never break the table.
- Preserve the order rows appear in `gaps.md`.
- Truncate long detail to `≤ 200` chars; suffix `… (see gaps.md#<id>)`.

### Step 7 — Atomic write

Write all approved files to `<workspace>/.aisdlc/staging/`, then move into place atomically. On any failure, roll back staging.

### Step 8 — Snapshot

Update `<workspace>/.aisdlc/last-emit.json`:

```json
{
  "aisdlc_version": "1.3.0",
  "generated_at": "<iso8601>",
  "agents_config_sha256": "<sha of agents.config.yaml>",
  "files": [
    { "path": "CLAUDE.md", "sha256": "...", "size": 1234, "emitter": "claude" },
    { "path": ".cursor/rules/10-bedev.mdc", "sha256": "...", "size": 5678, "emitter": "cursor" },
    ...
  ]
}
```

### Step 9 — Summary

```
aisdlc-emit complete.
Targets: <list>
Files written: <N>      (overwritten: <a>, new: <b>)
Files skipped: <c>      (hand-edited; manual diffs archived in .aisdlc/manual-edits/)
Files saved as .next: <d>

Roles per target:
  claude     : <list>
  cursor     : <list>
  copilot    : <list>
  codex       : <list (mirror)>
  antigravity : <list>
  windsurf    : <list>
```

## Hard rules

1. **Single source.** Same role content rendered for every emitter; only the wrapper differs.
2. **Hand-edit safety.** Never silently overwrite. Always archive manual diffs.
3. **Per-emitter frontmatter spec.** Don't improvise.
4. **Atomic write.** All-or-nothing.
5. **Snapshot every run.** `last-emit.json` is the source of truth for "what aisdlc owns".
6. **Persona literal.** Verify the literal `Gomzy the CTO > <specialization>` appears in every emitted role file.

## Failure modes

| Failure | Detection | Recovery |
|---|---|---|
| Template references unresolved `{{...}}` | Step 2 | Abort that role; report placeholder |
| Cursor `globs:` value missing for a role | Step 4 | Use `_aisdlc-lib/emitters/cursor.md` default; warn |
| `last-emit.json` missing entirely | Step 3 | Treat all existing files as first-time-emit conflicts (case 4) |
| Atomic write fails partway | Step 7 | Roll back staging; report state; do NOT update `last-emit.json` |
| User aborts mid-run | — | No partial commits; staging deleted |

## Idempotency

Same `agents.config.yaml` + same KB → byte-identical emit. The `agents_config_sha256` field in `last-emit.json` is the proof: if it matches and files match, no re-emit needed.

## Done-ness

- [ ] All targets in `emit_targets` covered.
- [ ] `CLAUDE.md` + `AGENTS.md` rendered.
- [ ] All role files emitted per target.
- [ ] Frontmatter spec honored per target.
- [ ] Hand-edits archived; user choices honored.
- [ ] `last-emit.json` updated.
- [ ] Summary printed.
