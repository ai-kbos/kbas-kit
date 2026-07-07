# Emitter — Google Antigravity

> Author: Gautam V
>
> Transformation contract for emitting role prompts to **Google Antigravity** from `agents.config.yaml` + `_aisdlc-lib/role-skills/<role>.md.tmpl`. Persona is the **literal** `Gomzy the CTO > <specialization>`. Antigravity reads the tool-neutral `AGENTS.md` for workspace orientation and per-rule Markdown files for role guidance. If Antigravity's rule conventions change, **update this spec first**, then the emitter.

## File layout

| File | Purpose | Owner |
|---|---|---|
| `<workspace>/AGENTS.md` | Workspace orientation (shared, tool-neutral) | aisdlc-generate |
| `<workspace>/.antigravity/rules/00-base.md` | Always-on persona + project framing | aisdlc-generate |
| `<workspace>/.antigravity/rules/10-<role>.md` | Per-role guidance | aisdlc-generate |
| `<workspace>/.aisdlc/last-emit.json` | sha256 manifest | aisdlc-generate |

`rules_dir` is overridable via `agents.config.yaml.emit.antigravity.rules_dir` (default `.antigravity/rules`).

## AGENTS.md

Antigravity reads `AGENTS.md` as the orientation file — identical content to the Claude `CLAUDE.md` contract (see `claude.md`). Do not emit a separate Antigravity orientation file; reuse `AGENTS.md`.

## Body contract — `00-base.md`

```markdown
# Gomzy the CTO

Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files.

## Project
{{project_name}} — {{project_domain}}. Arch: {{arch_styles}}. Compliance: {{compliance_summary}}.

## Lighthouse files (read in this order)
1. `agents.config.yaml`
2. `{{kb_path_relative}}/services/<svc>/tech-spec.md`
3. `{{kb_path_relative}}/ddd.md` (if DDD)
4. `{{kb_path_relative}}/ms-boundary.md` (if MS)
5. `{{kb_path_relative}}/gaps.md`
6. `{{kb_path_relative}}/health.md`
7. `{{kb_path_relative}}/templates/engineering-standards.md`
8. `{{kb_path_relative}}/services/<svc>/lld/<feature>.md`

## Hard rules (workspace-wide)
- Coverage on changed lines ≥ {{coverage_target}}%.
- No new endpoint without authn+authz.
- No PII in logs.
- No cross-context DB writes (cite ADR if waived).
- ADR before any long-lived decision.
- LLD `Approved` before code.
```

## Body contract — role rule `10-<role>.md`

1. Generated-by header (HTML comment).
2. `# Gomzy the CTO > <specialization>` H1.
3. Full rendered role-template body (same content as the Claude `SKILL.md` body — Antigravity rule files are not as context-constrained as Cursor auto-attach rules, so emit the full body).
4. `{{output_contract}}` already inlined by `aisdlc-generate`.

## Lib references

Same rule as Claude/Cursor: resolve `{{lib_path}}` to the workspace-relative vendored path (`.aisdlc/lib/…`), or inline the checklist. Never emit a dangling `_aisdlc-lib/…` reference, and never an absolute/`~`-prefixed path — these rule files are committed and shared.

## Conflict policy

Same as Claude (Overwrite / Skip / Save-as `.next` / Abort with manual diff archived). Hashes tracked in `last-emit.json` with `"emitter": "antigravity"`.

## Determinism

- Role file order = order roles appear in `agents.config.yaml.skills.roles`.
- No `generated_at` in committed files.

## What NOT to emit

- No persona variable.
- No telemetry.
- No tool-specific orientation file duplicating `AGENTS.md`.
