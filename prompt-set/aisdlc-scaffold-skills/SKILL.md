---
name: aisdlc-scaffold-skills
description: Renders the workspace-level role skills (.claude/skills/<role>/SKILL.md) from lib/role-skills/<role>.md.tmpl + agents.config.yaml + KB content. One pass; idempotent; hand-edit-safe.
author: Gautam V
version: 1.0.0
---

# Skill: aisdlc-scaffold-skills

**Persona:** **Gomzy the CTO > Prompt Engineering**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files.

**Purpose:** Render workspace role skills from templates + KB placeholders. Single pass; idempotent.

**Recommendation:** Do not hand-edit emitted skills — change `agents.config.yaml`, KB, or `lib/role-skills/*.md.tmpl`, then re-run emit.

## Inputs

- `<workspace>/agents.config.yaml`
- `_aisdlc-lib/role-skills/<role>.md.tmpl` for each `role ∈ skills.roles`
- `_aisdlc-lib/role-skills/_persona-traits.md` (partial → `{{persona_traits}}` — always injected)
- `_aisdlc-lib/role-skills/_output-contract.md` (partial → `{{output_contract}}`)
- `_aisdlc-lib/role-skills/_persona-traits.md` (partial → `{{persona_traits}}` — always injected)
- `_aisdlc-lib/persona.md` (literal persona reference)
- `_aisdlc-lib/arch-styles.md` (role-applicability matrix)
- `<kb>/gaps.md`, `<kb>/services/<svc>/tech-spec.md`, `<kb>/ddd.md`, `<kb>/ms-boundary.md` (placeholder resolution)

## Outputs

- `<workspace>/.claude/skills/<role>/SKILL.md` per role.
- Hash entries into `<workspace>/.aisdlc/last-emit.json`.

## Pipeline

### Step 1 — Resolve role packs + filter by arch styles

1. If `agents.config.yaml.skills.role_packs[]` is set, expand to roles per `_aisdlc-lib/arch-styles.md` pack table; **union** with `skills.roles[]`. Drop duplicates.
2. Cross-reference final role list against the role-applicability matrix in `_aisdlc-lib/arch-styles.md`. Warn the user if a requested role doesn't apply to their arch styles (e.g., `fedev` for a `library_sdk`-only project, or `sre` for `library_sdk`). Confirm before proceeding.
3. Each role MUST have a corresponding `_aisdlc-lib/role-skills/<role>.md.tmpl`. If missing → abort with template-bug error.

### Step 2 — Resolve placeholders

#### Direct fields (from `agents.config.yaml`)

- `{{project_name}}`, `{{project_domain}}`, `{{coverage_target}}`, `{{review_strictness}}`, `{{conventions_commit}}`, etc.

#### Computed

- `{{kb_path_relative}}` = `path.relative(workspace_root, kb_path)`.
- `{{compliance_summary}}` = `compliance.regimes.join(", ") || "none"`.
- `{{stack_be_summary}}`, `{{stack_fe_summary}}` = stitched from `stack.*`.
- `{{has_ddd}}` = arch.styles ⊇ `ddd_microservices` ∨ `modular_monolith` ∨ `event_driven`.
- `{{has_ms_boundary}}` = arch.styles ⊇ `ddd_microservices`.
- `{{has_compliance}}` = `compliance.regimes.length > 0`.
- `{{lib_path}}` = the runtime-resolvable lib root (see **Step 2a — lib path resolution**). Use it for every `playbooks/…` reference so emitted skills point at a path that actually exists at runtime.
- `{{output_contract}}` = if `persona.output_style == "terse"` (default), the **rendered body** of `_aisdlc-lib/role-skills/_output-contract.md` (strip its HTML comments); if `"standard"`, the empty string. Inlined verbatim — never a path reference — because tools do not read `_aisdlc-lib/` at runtime.
- `{{persona_traits}}` = **always** the rendered body of `_aisdlc-lib/role-skills/_persona-traits.md` (strip HTML comments). Inlined verbatim after every `**Persona:**` line. Never shorten or omit.
- `{{has_design_skill}}` = `skills.design_skill` is set and non-empty.
- `{{design_skill}}` = `skills.design_skill` (e.g. `nitro-design`).
- `{{design_skill_path}}` = resolved path to that skill's `SKILL.md` (`.claude/skills/<design_skill>/SKILL.md` if workspace-local, else the user-level skills dir). Used only when `{{has_design_skill}}`.

### Step 2a — lib path resolution (runtime-safe references)

Tools (Claude / Cursor / Copilot / others) do **not** read `_aisdlc-lib/` as a workspace-relative path. Resolve `{{lib_path}}` once, in this order, and substitute it everywhere a template writes `{{lib_path}}/…`:

1. `agents.config.yaml.lib_path` if explicitly set (absolute or workspace-relative).
2. `<workspace>/.aisdlc/lib` if it exists (vendored copy).
3. The user-level install symlink `~/.claude/skills/_aisdlc-lib` (created by `install.sh`) — emit as an **absolute** path so the reference resolves from any workspace.

If none resolve, do not emit dangling `_aisdlc-lib/…` strings: instead **inline** the referenced playbook's checklist into the skill (same rule as `{{output_contract}}`), or drop the reference and note it in the emit summary. A reference a tool cannot open is a bug.

#### Looked up from KB

- `{{compliance_touchpoints}}` ← aggregated from tech-spec §14 across services.
- `{{be_anti_patterns}}` ← from `gaps.md`, category ∈ {Architecture, Service-level} ∩ BE services.
- `{{fe_anti_patterns}}` ← from `gaps.md`, category = Frontend.
- `{{data_anti_patterns}}` ← from `gaps.md`, category = Data.
- `{{devops_anti_patterns}}` ← from `gaps.md`, category = Infra-DevOps.
- `{{security_anti_patterns}}` ← from `gaps.md`, category = Security ∪ Compliance.
- `{{waivers}}` ← from `gaps.md`, category = Waivers, status = WAIVED (rendered into LLD §16, PR-checklist §0a, reviewer skill).
- `{{observability_summary}}` ← stitched from `agents.config.yaml.observability.*`.
- `{{be_conventions}}`, `{{fe_conventions}}` ← from tech-spec §12 aggregated.
- `{{reviewer_hard_blocks}}` ← derived from S1 gaps; deduped to project-specific items.
- `{{reviewer_request_changes}}` ← derived from S2 gaps; deduped.
- `{{adr_impact_checklist}}` ← derived from `arch.styles` + `compliance.regimes`.
- `{{anti_patterns_for_lld}}` ← top-N S1/S2 gaps by service (where N=10 by default).

### Step 3 — Conditional sections

Mustache-style helpers in role templates:
- `{{#has_ddd}} … {{/has_ddd}}`
- `{{#has_ms_boundary}} … {{/has_ms_boundary}}`
- `{{#has_compliance}} … {{/has_compliance}}`
- `{{#has_design_skill}} … {{/has_design_skill}}` and its inverse `{{^has_design_skill}} … {{/has_design_skill}}`
- `{{#each <list>}} … {{/each}}`

Render per emitter spec (`_aisdlc-lib/emitters/claude.md`).

### Step 4 — Persona enforcement

Persona is **literal** (`Gomzy the CTO > <specialization>`) — already inline in templates. If the emitter encounters `{{persona_name}}` anywhere in a template, it MUST refuse to render that role and report:

```
Template bug detected: {{persona_name}} found in role-skills/<role>.md.tmpl
Persona is literal per `_aisdlc-lib/persona.md`. Fix the template.
```

### Step 5 — Hand-edit detection

For each target file `<workspace>/.claude/skills/<role>/SKILL.md`:
1. If the file does not exist → safe to write.
2. If the file exists and starts with the aisdlc generated-by header AND its sha256 matches `<workspace>/.aisdlc/last-emit.json`:
   - Safe to overwrite.
3. If the file exists but the sha256 disagrees (was hand-edited):
   - Save the current file to `<workspace>/.aisdlc/manual-edits/<role>-<timestamp>.md`.
   - Ask user: **Overwrite / Save manual diff and overwrite / Abort**.

### Step 6 — Render

For each role:
1. Read `_aisdlc-lib/role-skills/<role>.md.tmpl`.
2. **Normalize lib references.** Rewrite any literal `_aisdlc-lib/` prefix in the template body to `{{lib_path}}/` so legacy templates resolve through Step 2a. (Templates may also use `{{lib_path}}` directly.)
3. **Inject output contract.** If the template contains an explicit `{{output_contract}}` placeholder, substitute there. Otherwise, when `persona.output_style == "terse"`, auto-insert the rendered `_output-contract.md` body immediately after the persona block (the line starting `Asks first…` / first paragraph under the `# Skill:` H1). When `"standard"`, insert nothing. This guarantees every role carries the contract without editing each template.
4. Resolve placeholders (Step 2).
5. Resolve conditionals (Step 3).
6. Verify no `{{` remains (Step 4 also applies generally — unresolved placeholders are template bugs).
7. Prepend the generated-by header:
   ```
   <!-- generated by aisdlc 1.0.0 — do not hand-edit; edit agents.config.yaml + re-run aisdlc-emit -->
   ```
8. Write to `<workspace>/.claude/skills/<role>/SKILL.md`.

### Step 7 — Snapshot

Update `<workspace>/.aisdlc/last-emit.json`:
```json
{
  "aisdlc_version": "1.3.0",
  "generated_at": "2026-...",
  "files": [
    { "path": ".claude/skills/adr/SKILL.md", "sha256": "...", "size": 1234 },
    ...
  ]
}
```

## Hard rules

1. **One template per role.** No bespoke role files outside `lib/role-skills/`.
2. **Same placeholder resolution everywhere.** Single source of rules.
3. **Idempotent.** Same input → byte-identical output.
4. **Hand-edit safety.** Never silently overwrite.
5. **No persona variable.** Persona is literal.
6. **Header on every file.**

## Failure modes

| Failure | Detection | Recovery |
|---|---|---|
| `{{persona_name}}` in a template | Step 4 | Refuse; report template bug |
| Unresolved `{{ }}` after rendering | Step 6 | Refuse that file; report which placeholder |
| Hand-edit detected | Step 5 | Save + ask; never silent overwrite |
| Role requested but not applicable to arch styles | Step 1 | Warn; ask user to confirm or remove from `skills.roles` |

## Output mapping

This skill writes the **Claude-target** rendering. Cursor + Copilot rendering is `aisdlc-emit`'s job (it reads the same template content but wraps differently per emitter spec).

## Done-ness

- [ ] One file per applicable role.
- [ ] All placeholders resolved.
- [ ] Generated-by headers present.
- [ ] Hand-edit detection ran.
- [ ] `last-emit.json` updated.
