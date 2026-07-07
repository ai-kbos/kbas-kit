# Emitter — Windsurf (Codeium)

> Author: Gautam V
>
> Transformation contract for emitting role prompts to **Windsurf** from `agents.config.yaml` + `_aisdlc-lib/role-skills/<role>.md.tmpl`. Persona is the **literal** `Gomzy the CTO > <specialization>`. Windsurf reads `AGENTS.md` plus `.windsurf/rules/*.md`. If Windsurf's rule conventions change, **update this spec first**, then the emitter.

## File layout

| File | Purpose | Owner |
|---|---|---|
| `<workspace>/AGENTS.md` | Workspace orientation (shared, tool-neutral) | aisdlc-generate |
| `<workspace>/.windsurf/rules/00-base.md` | Always-on persona + project framing | aisdlc-generate |
| `<workspace>/.windsurf/rules/10-<role>.md` | Per-role guidance | aisdlc-generate |
| `<workspace>/.aisdlc/last-emit.json` | sha256 manifest | aisdlc-generate |

`rules_dir` is overridable via `agents.config.yaml.emit.windsurf.rules_dir` (default `.windsurf/rules`).

## Frontmatter contract — `.windsurf/rules/<n>-<name>.md`

Windsurf rules support an activation mode. Emit:

```yaml
---
trigger: model_decision
description: <role one-liner ≤ 200 chars>
---
```

- `00-base.md` uses `trigger: always_on`.
- Each `10-<role>.md` uses `trigger: model_decision` with the role one-liner so Windsurf attaches it when relevant. (Per-glob attachment is not assumed; keep it description-driven.)

## Body contract — `00-base.md`

Same body as the Antigravity `00-base.md` (persona + project + lighthouse + hard rules), under the frontmatter above.

## Body contract — role rule `10-<role>.md`

1. Frontmatter (above).
2. `# Gomzy the CTO > <specialization>` H1.
3. Full rendered role-template body (same content as the Claude `SKILL.md` body).
4. `{{output_contract}}` already inlined by `aisdlc-generate`.

Windsurf rule files have a soft character budget (~6k chars/file is a safe target). If a rendered role body exceeds it, trim to: persona, when-to-use, top 5–10 hard rules, workflow one-liners, anti-patterns (≤10), DoD — and end with `> Full guidance: see AGENTS.md`. Same trimming policy as the Cursor auto-attach rule.

## AGENTS.md

Windsurf reads `AGENTS.md` as orientation — identical content to the Claude `CLAUDE.md` contract. Reuse it; do not emit a separate Windsurf orientation file.

## Lib references

Resolve `{{lib_path}}` to the workspace-relative vendored path (`.aisdlc/lib/…`), or inline. Never emit dangling `_aisdlc-lib/…`, and never an absolute/`~`-prefixed path — these rule files are committed and shared.

## Conflict policy

Same as Claude. Hashes tracked in `last-emit.json` with `"emitter": "windsurf"`.

## Determinism

- Role file order = order roles appear in `agents.config.yaml.skills.roles`.
- No `generated_at` in committed files.

## What NOT to emit

- No persona variable.
- No telemetry.
- No `.windsurfrules` legacy single-file (superseded by `.windsurf/rules/`). If present, `aisdlc-migrate` ingests it; otherwise do not create.
