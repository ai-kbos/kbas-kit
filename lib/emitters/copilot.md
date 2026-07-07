# Emitter — GitHub Copilot

> Author: Gautam V
>
> Transformation contract for emitting role prompts to GitHub Copilot from `agents.config.yaml` + `_aisdlc-lib/role-skills/<role>.md.tmpl`. Persona is the **literal** `Gomzy the CTO > <specialization>`.

## File layout

| File | Purpose | Owner |
|---|---|---|
| `<workspace>/.github/copilot-instructions.md` | Per-repo instructions read by Copilot Chat | aisdlc-generate |
| `<workspace>/.github/prompts/<role>.prompt.md` | Slash-command prompt files (Copilot custom prompts) | aisdlc-generate |
| `<workspace>/AGENTS.md` | Workspace orientation (Copilot CLI / coding agent reads this when present) | aisdlc-generate (shared with Cursor) |
| `<workspace>/.aisdlc/last-emit.json` | sha256 manifest | aisdlc-generate |

## Frontmatter contract — `.prompt.md`

```yaml
---
mode: agent
description: <one-liner>
---
```

Rules:
- `mode: agent` for prompts that take action (most). Use `mode: ask` for prompts that strictly converse (none in our default set; reviewer is `agent`).
- `description` ≤ 200 chars.
- No additional keys. Copilot tolerates them but Cursor does not, so keep it minimal for the rare case both tools read the same file.

## Body contract — `.prompt.md`

1. Generated-by header (HTML comment).
2. `# Gomzy the CTO > <specialization>` H1.
3. Full role-template body (same as Claude SKILL.md body — Copilot's prompt files don't have a strict size budget, and Copilot Chat will scope context as needed).
4. Trailing `> Project lighthouse: AGENTS.md, `<kb_path>/`gaps.md, services/<svc>/tech-spec.md.`

## Body contract — `copilot-instructions.md`

```markdown
# {{project_name}} — Copilot instructions

> Persona: Gomzy the CTO. Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files.

## Project

- Domain: {{project_domain}}
- Arch: {{arch_styles}}
- KB: `{{kb_path_relative}}/`
- Stack: {{stack_summary}}
- Compliance: {{compliance_summary}}

## Hard rules

- Coverage on changed lines ≥ {{coverage_target}}%.
- No new endpoint without authn+authz.
- No PII in logs.
- No cross-context DB writes.
- ADR before long-lived decisions.
- LLD `Approved` before code.

## Lighthouse files

1. `agents.config.yaml`
2. `{{kb_path_relative}}/services/<svc>/tech-spec.md`
3. `{{kb_path_relative}}/ddd.md` (if DDD)
4. `{{kb_path_relative}}/ms-boundary.md` (if MS)
5. `{{kb_path_relative}}/gaps.md`
6. `{{kb_path_relative}}/health.md`
7. `{{kb_path_relative}}/templates/engineering-standards.md`
8. `{{kb_path_relative}}/services/<svc>/lld/<feature>.md`

## Available custom prompts

`/adr`, `/lld`, `/bedev`, `/fedev`, `/fsdev`, `/agentdev`, `/reviewer`, `/devops`, `/security`, `/data` (per enabled roles).

## House style (project-wide)

{{house_style}}
```

`{{house_style}}` is composed by the emitter from:
- `agents.config.yaml.standards.style`
- `agents.config.yaml.standards.naming`
- `agents.config.yaml.standards.errors`
- `agents.config.yaml.standards.tests`
- `agents.config.yaml.persona.overrides` (if set — appended verbatim)

## Conflict policy

Same as Claude / Cursor (Overwrite / Skip / Save-as `.next` / Abort; manual diffs archived to `.aisdlc/manual-edits/`).

## Escaping rules

Same as Claude. Note that Copilot Chat strips the YAML frontmatter and renders the body — so the body's H1 should be a clean `# <title>`.

## Determinism

- House-style sub-blocks emitted in fixed order: style → naming → errors → tests → overrides.
- Prompt file order matches `agents.config.yaml.skills.roles`.
- No `generated_at` in committed files.

## What NOT to emit

- No persona variable.
- No `description` keys with quotes that need shell-style escaping; Copilot's parser is brittle, keep them plain.
- No global `.copilot/*` directory; only `.github/copilot-instructions.md` and `.github/prompts/*.prompt.md` are recognized.

## Auth boundary

Copilot reads:
- `.github/copilot-instructions.md` — automatic in Copilot Chat for the repo.
- `.github/prompts/*.prompt.md` — when invoked by the user (`/<name>` in Copilot Chat).
- `AGENTS.md` — recognized by Copilot's coding agent / CLI.

Copilot does NOT read `_aisdlc-lib/`. Inline what's needed into the prompt body, or rely on Copilot's file-reading capability with explicit "read this file" instructions.

## Coding-agent (PR-bot) considerations

If the project uses Copilot's coding agent (PR-bot) feature:

- The agent reads `AGENTS.md` for workspace orientation.
- The agent does NOT auto-pick a role; it picks tools and files based on the task description in the issue / PR.
- The prompt files become discoverable but not auto-invoked.

Recommendation: keep `AGENTS.md` precise about which lighthouse files to consult and which gaps to NOT reintroduce. The agent's quality is bounded by `AGENTS.md` clarity.

## Versioning

The aisdlc generated-by header carries the version. Frontmatter does not.
