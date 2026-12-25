# Emitter — GitHub Copilot

> Author: Gautam V
>
> Transformation contract for emitting role prompts to GitHub Copilot from `agents.config.yaml` + `_kbas-lib/role-skills/<role>.md.tmpl`. Persona is the **literal** `Gomzy the CTO > <specialization>`.

## File layout

| File | Purpose | Owner |
|---|---|---|
| `<workspace>/.github/copilot-instructions.md` | Per-repo instructions read by Copilot Chat | kbas-generate |
| `<workspace>/.github/prompts/<role>.prompt.md` | Role slash prompts (`/bedev`, `/lld`, …) | kbas-generate |
| `~/.copilot/skills/<meta>/SKILL.md` | Personal meta-skills (`/kbas-onboard`, `/kbas-discover`, …) | `install.sh` symlink of `prompt-set/<meta>/` |
| `~/.copilot/skills/_kbas-lib` | Kit templates, playbooks, question bank | `install.sh` symlink of `lib/` |
| `<workspace>/AGENTS.md` | Workspace orientation (Copilot CLI / coding agent reads this when present) | kbas-generate (shared with Cursor) |
| `<workspace>/.kbas/last-emit.json` | sha256 manifest | kbas-generate |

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

Same as Claude / Cursor (Overwrite / Skip / Save-as `.next` / Abort; manual diffs archived to `.kbas/manual-edits/`).

## Escaping rules

Same as Claude. Note that Copilot Chat strips the YAML frontmatter and renders the body — so the body's H1 should be a clean `# <title>`.

## Determinism

- House-style sub-blocks emitted in fixed order: style → naming → errors → tests → overrides.
- Prompt file order matches `agents.config.yaml.skills.roles`.
- No `generated_at` in committed files.

## What NOT to emit

- No persona variable.
- No `description` keys with quotes that need shell-style escaping; Copilot's parser is brittle, keep them plain.
- Do not emit meta-skills (`kbas-*`, `aisdlc-guide`) into the repo. `install.sh` links those into `~/.copilot/skills/<name>/` (same `SKILL.md` Claude uses). Copilot lists that directory as personal agent skills and exposes each `name` as `/<name>`.

## Auth boundary

Copilot reads:
- `~/.copilot/skills/<name>/SKILL.md` — personal agent skills, user-invoked as `/<name>` in Copilot Chat and loaded when the description matches. This is where `/kbas-*` lives after `kbas install`. The Copilot harness does not read `~/.claude/skills/`; VS Code's deprecated Local harness reads both, so `/kbas-*` may be listed twice there (opt out with `KBAS_TARGETS=claude`).
- `.github/copilot-instructions.md` — automatic in Copilot Chat for the repo.
- `.github/prompts/*.prompt.md` — role prompts, when invoked by the user (`/<role>` in Copilot Chat).
- `.github/skills/`, `.claude/skills/`, `.agents/skills/` — project skills inside the repo (not used for kit meta-commands).
- `AGENTS.md` — recognized by Copilot's coding agent / CLI.

Generated role files must inline what they need or point at a workspace-relative path. The personal `_kbas-lib` symlink next to `~/.copilot/skills/<meta>/` is for meta-skills only; do not emit `~/.copilot/skills/_kbas-lib` into a committed file.

## Coding-agent (PR-bot) considerations

If the project uses Copilot's coding agent (PR-bot) feature:

- The agent reads `AGENTS.md` for workspace orientation.
- The agent does NOT auto-pick a role; it picks tools and files based on the task description in the issue / PR.
- The prompt files become discoverable but not auto-invoked.

Recommendation: keep `AGENTS.md` precise about which lighthouse files to consult and which gaps to NOT reintroduce. The agent's quality is bounded by `AGENTS.md` clarity.

## Versioning

The KBAS generated-by header carries the version. Frontmatter does not.
