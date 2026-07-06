# Emitter — Codex CLI

> Author: Gautam V
>
> Transformation contract for emitting role prompts to **Codex CLI** from `agents.config.yaml` + `_aisdlc-lib/role-skills/<role>.md.tmpl`. Persona is the **literal** `Gomzy the CTO > <specialization>`. Codex reads the tool-neutral `AGENTS.md` for orientation and mirrors role skills under `.codex/skills/`.

## File layout

| File | Purpose | Owner |
|---|---|---|
| `<workspace>/AGENTS.md` | Workspace orientation (shared, tool-neutral) | aisdlc-generate |
| `<workspace>/.codex/skills/<role>/SKILL.md` | Per-role skill (mirror of the Claude render) | aisdlc-generate |
| `<workspace>/.aisdlc/last-emit.json` | sha256 manifest | aisdlc-generate |

`skills_dir` is overridable via `agents.config.yaml.emit.codex.skills_dir` (default `.codex/skills`).

## Rendering

Codex skills are a **byte-identical mirror** of the Claude `.claude/skills/<role>/SKILL.md` render (same frontmatter, same body, same generated-by header). The emitter does NOT re-render content; it copies the Claude output into `.codex/skills/<role>/SKILL.md`. This guarantees `.claude`, `.codex`, and any `.agents` mirror never drift — a single source render, multiple sinks.

> Rationale: in practice these three trees were hand-synced and drifted. Mirroring from one render is the fix.

## AGENTS.md

Codex reads `AGENTS.md` (shared with Cursor / Antigravity / Windsurf). Reuse it; do not emit a Codex-specific orientation file.

## Conflict policy

Same as Claude (Overwrite / Skip / Save-as `.next` / Abort, manual diff archived). Hashes tracked in `last-emit.json` with `"emitter": "codex"`. A mirror file whose source (`.claude/skills/<role>/SKILL.md`) is unchanged is itself unchanged — no prompt.

## Determinism

- Mirror is a pure copy → byte-identical to the Claude render.
- No `generated_at` in committed files.

## What NOT to emit

- No persona variable.
- No telemetry.
- No independently rendered body (always mirror Claude).
