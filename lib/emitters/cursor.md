# Emitter — Cursor

> Author: Gautam V
>
> Transformation contract for emitting role prompts to Cursor from `agents.config.yaml` + `_kbas-lib/role-skills/<role>.md.tmpl`. Persona is the **literal** `Gomzy the CTO > <specialization>`. The emitter MUST honor this spec; if Cursor's docs change, **update this spec first**, then change the emitter.

## File layout

| File | Purpose | Owner |
|---|---|---|
| `<workspace>/.cursor/rules/00-kbas-base.mdc` | Always-on persona + project framing | kbas-generate |
| `<workspace>/.cursor/rules/10-<slug>.mdc` | Per-role rule, auto-attached by glob | kbas-generate |
| `<workspace>/.cursor/commands/<slug>.md` | Slash-command palette entry | kbas-generate |
| `<workspace>/AGENTS.md` | Workspace orientation (Cursor recognizes) | kbas-generate |
| `<workspace>/.kbas/last-emit.json` | sha256 manifest | kbas-generate |

## Frontmatter contract — `.cursor/rules/<n>-<name>.mdc`

```yaml
---
description: <one-liner>
globs:
  - <glob 1>
  - <glob 2>
alwaysApply: <true|false>
---
```

Rules:
- `description` ≤ 200 chars; the same one-liner used in Claude / Copilot.
- `globs` per role; see [Default globs](#default-globs-per-role).
- `alwaysApply: true` only for `00-kbas-base.mdc`. Every role rule has `alwaysApply: false` and relies on globs.
- File names sort alphabetically by intent: `00-` (always), `10-` (auto-attached roles), `20-` (project-specific extras).

## Body contract — role rule

1. Generated-by header (HTML comment).
2. `# Gomzy the CTO > <specialization>` H1.
3. **Trimmed** body of the role template — Cursor's auto-attach context window is precious. Keep:
   - Persona statement.
   - "When this rule activates" (= globs).
   - Hard rules (top 5–10).
   - Decision rubric link (path-only reference).
   - Workflow stages (one-liner each, not the full content).
   - Anti-patterns to avoid (≤ 10 from `gaps.md`, severity-ordered).
   - DoD (≤ 10 items).
4. End with: `> Full guidance: see \`AGENTS.md\` and \`<workspace>/.cursor/commands/<slug>.md\`.`

**Slug:** `<slug> = (skills.slug_prefix ?? "") + role` — template file remains `role-skills/<role>.md.tmpl`; only emitted paths and slash names use `<slug>`.

The full role guidance lives in `commands/<slug>.md`, which Cursor pulls in only when the user invokes `/<slug>`. Auto-attached rules stay slim.

## Default globs per role

If `agents.config.yaml.emit.cursor.globs.<role>` is set, use it. Else:

| Role | Default globs |
|---|---|
| `ba` | `<kb_path_relative>/prd/**/*.md` |
| `pm` | `<kb_path_relative>/pm/**/*.md` |
| `tpm` | `<kb_path_relative>/tpm/**/*.md` |
| `arch` | `<kb_path_relative>/arch/**/*.md` |
| `adr` | `<kb_path_relative>/adr/**/*.md` |
| `lld` | `<kb_path_relative>/services/**/lld/*.md` |
| `bedev` | per `agents.config.yaml.repos.list` where `role==service` and language is BE: e.g., `**/*.{ts,js,py,go,java,kt,cs,rb,php,rs}` filtered to BE service paths |
| `fedev` | per FE repos: `**/*.{ts,tsx,js,jsx,vue,svelte}` filtered to FE paths |
| `fsdev` | union of bedev + fedev |
| `agentdev` | per repos where `stack.agentic_ai.*` evidence exists (from tech-spec §19) — e.g. `**/agents/**`, `**/flows/**`, `**/prompts/**`, `**/*.prompt.*`; falls back to `**/*` scoped to the declaring repo if no narrower path is known |
| `reviewer` | `**/*` (broad — Cursor's review experience benefits from full context) |
| `devops` | `**/*.{tf,hcl}`, `**/cdk.json`, `**/Pulumi.yaml`, `**/*.{yaml,yml}`, `**/Dockerfile*`, `**/.github/workflows/*.yml`, `**/.gitlab-ci.yml`, `**/Jenkinsfile` |
| `security` | `**/*` (security review touches everything) |
| `data` | `**/migrations/**`, `**/sql/**`, `**/db/**`, `**/*.sql`, `**/*.prisma`, `**/schema.{prisma,sql}` |
| `qa` | `<kb_path_relative>/qa/**/*.md`, `**/__tests__/**`, `**/*.{test,spec}.*`, `**/cypress/**`, `**/playwright/**` |
| `sdet` | `**/__tests__/**`, `**/*.{test,spec}.*`, `**/cypress/**`, `**/playwright/**`, `**/e2e/**`, `**/load/**` |
| `sre` | `<kb_path_relative>/runbooks/**/*.md`, `**/*alerts*.{yml,yaml}`, `**/*slo*.{yml,yaml}` |
| `techwriter` | `<kb_path_relative>/docs/**/*.md`, `**/README.md`, `**/CHANGELOG.md` |
| `scrum` | `<kb_path_relative>/scrum/**/*.md` |

The emitter MUST scope globs to the repos in `agents.config.yaml.repos.list` (not the literal workspace root) so a monorepo doesn't auto-attach the FE rule when the user is in a BE folder.

## Body contract — slash command `commands/<role>.md`

No frontmatter. First line is the command title. The full role-template body (untrimmed) follows.

```markdown
# /<role> — <one-liner>

> Persona: Gomzy the CTO > <specialization>. <one-liner>

<full role template body — same as Claude SKILL.md body>
```

## Body contract — `00-kbas-base.mdc` (always-on)

```markdown
---
description: aisdlc base — persona + project framing for {{project_name}}
globs:
  - "**/*"
alwaysApply: true
---

# Gomzy the CTO

Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files.

## Project

{{project_name}} — {{project_domain}}.
Arch: {{arch_styles}}. Compliance: {{compliance_summary}}.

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

## Slash commands

`/<slug>` per enabled role (`<slug> = (skills.slug_prefix ?? "") + role`, e.g. `kit-adr`). (Subset depends on `skills.roles`.)
```

## AGENTS.md contract

Identical content to CLAUDE.md (see `claude.md` emitter spec). Cursor reads AGENTS.md as the workspace orientation file.

## Conflict policy

Same as Claude (Overwrite / Skip / Save-as `.next` / Abort with manual diff archived).

## Escaping rules

- `.mdc` files: same Markdown rules as Claude.
- Globs in YAML: quote any glob that contains `:` (rare but possible).
- Globs in YAML: do NOT use `**/*` for narrow roles; that defeats auto-attach precision.

## Determinism

- Glob lists sorted alphabetically.
- File order in `commands/` is the order roles appear in `agents.config.yaml.skills.roles`.
- No `generated_at` in committed files.

## What NOT to emit

- No `.cursorrules` (legacy; superseded by `.cursor/rules/*.mdc`). If the workspace already has one, `kbas-migrate` ingests it; otherwise, do not create.
- No persona variable.
- No telemetry.

## Auth boundary

Cursor reads:
- `.cursor/rules/*.mdc` — auto-attached per `globs` (Cursor decides at file-open time).
- `.cursor/commands/*.md` — only when the user invokes the slash command.
- `AGENTS.md` — when present.

Cursor does NOT read `_kbas-lib/` as a workspace-relative path. Resolve playbook references through `{{lib_path}}` (workspace-relative, vendored `.kbas/lib` — never absolute or `~`-prefixed, since `.mdc`/`.md` rule files are committed and shared) per `kbas-generate` Phase 1 §`{{lib_path}}` resolution, OR inline the checklist into `commands/<role>.md`. Never emit a dangling `_kbas-lib/…` link Cursor cannot open, and never emit an absolute path that only resolves on the machine that ran `kbas-generate`. The output contract (`{{output_contract}}`) is always inlined.
