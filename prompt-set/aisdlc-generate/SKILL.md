---
name: aisdlc-generate
description: One skill, every render. Creates the KB tree (first run only) and renders role-skill / rule files for every configured tool target — Claude, Cursor, Copilot, Codex, Antigravity, Windsurf — from the same canonical agents.config.yaml + KB content. No target is treated as canonical; every one of them goes through the identical pipeline. Idempotent; hand-edit-safe; dry-run by default. Replaces the old aisdlc-scaffold-kb / aisdlc-scaffold-skills / aisdlc-emit split (aisdlc 2.0.0).
author: Gautam V
version: 1.0.0
---

# Skill: aisdlc-generate

**Persona:** **Gomzy the CTO > Generation**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files.

## Purpose

Turn canonical `agents.config.yaml` + KB content into every file a human or an AI tool actually reads — the KB directory tree (once) and every configured tool's role-skill / rule files (every time content changes). One skill, one mental model: **"give me my files."**

**Recommendation:** Re-run whenever `agents.config.yaml`, KB content, or `lib/role-skills/*.md.tmpl` changes. Safe to re-run anytime — Phase 0 is a no-op once the KB exists.

> **Naming history:** aisdlc 1.x split this into three skills (`aisdlc-scaffold-kb`, `aisdlc-scaffold-skills`, `aisdlc-emit`) with `scaffold-skills` secretly Claude-only and `emit` covering every other tool. That asymmetry was itself a small tech-agnosticism smell as well as a naming one. aisdlc 2.0.0 merges all three: every tool target — Claude included — is just one row in the same loop.

## Inputs

- `<workspace>/agents.config.yaml` (must exist — this skill never runs before `aisdlc-onboard`'s config write).
- `_aisdlc-lib/templates/kb-readme.md.tmpl`
- `_aisdlc-lib/templates/{adr,lld,tech-spec,gaps,health,pr-review-checklist,engineering-standards,prd,pr-faq,cross-team-plan,arch-spec,test-plan,gherkin.feature,runbook}.md.tmpl`
- `_aisdlc-lib/arch-styles.md` (emit matrix + role-applicability)
- `_aisdlc-lib/role-skills/<role>.md.tmpl` for each `role ∈ skills.roles`, plus `_persona-traits.md`, `_specialization.md`, `_output-contract.md`, `_scope-floor.md`, and `_focus-ref.md` partials
- `_aisdlc-lib/playbooks/prompt-structure.md` (ORBIT/SPARK/FOCUS spec — governs section shape of every rendered role; this skill never improvises a new section order)
- `_aisdlc-lib/persona.md` (literal persona reference)
- `_aisdlc-lib/emitters/{claude,cursor,copilot,codex,antigravity,windsurf}.md` (per-target wrapper specs)
- `<kb>/` content (for placeholder resolution: `gaps.md`, `services/<svc>/tech-spec.md`, `ddd.md`, `ms-boundary.md`, `agent-boundary.md`, …)
- `<workspace>/.aisdlc/last-emit.json` (previous snapshot, if any)

## Outputs

### Phase 0 — KB tree (only if `<kb_path>` doesn't exist yet or is empty)

```
<kb_path>/
├── README.md, .gitignore
├── adr/.gitkeep, services/<svc>/{tech-spec.md, lld/.gitkeep}, infra/.gitkeep, runbooks/.gitkeep
├── {prd,pm,tpm,arch,qa,docs/{dev,user},scrum}/.gitkeep   ← per enabled role
├── .aisdlc/{snapshots/.gitkeep, counters.json, scorecards.jsonl, health-history.jsonl, usage-ledger.jsonl}
├── health.md                          ← placeholder until first aisdlc-synthesize run
├── conventions.md                     ← placeholder until first aisdlc-synthesize run; empty when conventions.pattern_learning.enabled: false
└── templates/                         ← TEAM-OWNED overrides, see "Template resolution"
    ├── {adr,lld,tech-spec,gaps,health,conventions}.md.tmpl  ← always, placeholders intact
    ├── {prd,pr-faq,cross-team-plan,arch-spec,test-plan,gherkin.feature,runbook}.{md,feature}.tmpl  ← role-gated
    ├── pr-review-checklist.md             ← rendered once, fully resolved
    └── engineering-standards.md           ← rendered once, fully resolved
```

### Phase 1+ — Per-target render (every run)

| Target (`emit_targets ⊇`) | Files |
|---|---|
| `claude` | `<workspace>/.claude/skills/<role>/SKILL.md` per role; `<workspace>/CLAUDE.md` |
| `cursor` | `<workspace>/.cursor/rules/00-aisdlc-base.mdc` + `10-<role>.mdc` per role; `.cursor/commands/<role>.md` per role; `<workspace>/AGENTS.md` |
| `copilot` | `<workspace>/.github/copilot-instructions.md`; `.github/prompts/<role>.prompt.md` per role |
| `agents_md` | `<workspace>/AGENTS.md`; optional `.agents/skills/` mirror of the canonical render |
| `codex` | `<workspace>/AGENTS.md` (shared); `.codex/skills/<role>/SKILL.md` — byte-identical mirror of the canonical render |
| `antigravity` | `<workspace>/AGENTS.md` (shared); `.antigravity/rules/00-base.md` + `10-<role>.md` |
| `windsurf` | `<workspace>/AGENTS.md` (shared); `.windsurf/rules/00-base.md` + `10-<role>.md` |
| always | `<workspace>/.aisdlc/last-emit.json` (file → sha256 map) |

> **Single canonical render, multiple sinks.** Every target reads the same in-memory rendered role content (Phase 1). `codex` and `.agents/skills` mirror it byte-for-byte; every other target wraps it per its own emitter spec. `AGENTS.md` is shared and emitted once regardless of how many non-Claude targets are selected.

## Template resolution (KB override → kit default) — unchanged from prior releases

Two categories, both resolved KB-first:

- **Category A — per-instance templates** (`adr`, `lld`, `tech-spec`, `gaps`, `health`, `conventions`, `prd`, `pr-faq`, `cross-team-plan`, `arch-spec`, `test-plan`, `gherkin.feature`, `runbook`): `<kb>/templates/<name>.md.tmpl` wins if present (with `{{ }}` intact for future per-instance renders), else `_aisdlc-lib/templates/<name>.md.tmpl`.
- **Category B — standing policy docs** (`pr-review-checklist`, `engineering-standards`): rendered **once** in Phase 0 with every placeholder **fully resolved** from `agents.config.yaml`, written **without** the `.tmpl` suffix, then 100% team-owned — this skill never re-renders them.

Conditional KB files driven by `arch.styles` — see `_aisdlc-lib/arch-styles.md`'s emit matrix (unchanged). One exception: `agent-boundary.md` is **role-driven, not arch-style-driven** — seeded whenever `agentdev` ∈ resolved `skills.roles`, regardless of `arch.styles` (see arch-styles.md §"Role-driven artifact").

## Pipeline

### Phase 0 — KB scaffold (skip entirely if `<kb_path>` already exists and is non-empty)

1. **Validate.** `agents.config.yaml` exists and is schema-valid. `kb_path` is writable.
2. **Plan.** Compute the full KB file list (base + per-arch-style + per-service + Category A/B templates). Show it. Ask **"Apply?"**.
3. **Apply** (after confirm):
   1. `git init <kb_path>` if not already a repo.
   2. Write `.gitignore` (`.DS_Store`, `*.swp`, `node_modules`, `__pycache__`, `.venv`, `*.tmp`).
   3. Render `README.md` from `kb-readme.md.tmpl`.
   4. Seed `<kb>/templates/` — Category A verbatim with placeholders intact; Category B rendered once, fully resolved from `conventions.*` / `security_baseline.*` / `compliance.regimes` / `stack.agentic_ai.*` (§5a, only if `agentdev` ∈ `skills.roles`). If `agents.config.yaml.standards.*` is populated (brownfield, via `aisdlc-migrate`), append it to `engineering-standards.md`'s "Migrated from pre-existing rules" section for reconciliation — never silently drop it.
   5. Create per-service folders + tech-spec placeholders (greenfield) — see `## Greenfield placeholder` below.
   6. Create conditional arch-style files (placeholders for greenfield; left for `aisdlc-synthesize` to fill for brownfield). Also create `<kb>/agent-boundary.md` placeholder if `agentdev` ∈ `skills.roles` (role-driven — see above).
   7. Initialize `<kb>/.aisdlc/counters.json` (per `artifact-ids.md`) — zero-state (greenfield) or reconciled from filesystem max ids (brownfield, already-populated KB).
   8. Initialize `<kb>/.aisdlc/{scorecards,health-history,usage-ledger}.jsonl` empty; write `<kb>/health.md` and `<kb>/conventions.md` placeholders (the latter skipped/empty when `conventions.pattern_learning.enabled: false`).
   9. Suggest first commit: `chore(kb): scaffold knowledge base via aisdlc {{aisdlc_version}}` (do NOT auto-commit).
4. **Hash + report.** sha256 per file written → `<kb>/.aisdlc/scaffold.json`.

If `<kb_path>` already exists and has content, skip straight to Phase 1 — this makes `aisdlc-generate` safe to invoke on every run without re-litigating KB structure.

### Phase 1 — Render role content once (canonical, tool-neutral)

For each `role ∈ skills.roles` (expanded from `skills.role_packs[]` if set, unioned, cross-checked against `_aisdlc-lib/arch-styles.md`'s role-applicability matrix — warn + confirm if a requested role doesn't apply):

1. Read `_aisdlc-lib/role-skills/<role>.md.tmpl`.
2. **Resolve placeholders:**
   - *Direct* — `{{project_name}}`, `{{project_domain}}`, `{{coverage_target}}`, `{{review_strictness}}`, `{{conventions_commit}}`, `{{stack_agentic_ai_orchestration_framework}}`/`{{stack_agentic_ai_model_gateway}}`/`{{stack_agentic_ai_vector_store}}`/`{{stack_agentic_ai_eval_harness}}`/`{{stack_agentic_ai_session_state_store}}`/`{{stack_agentic_ai_prompt_storage}}`, etc. — dotted config path flattened to underscores, straight from `agents.config.yaml`.
   - *Computed* — `{{kb_path_relative}}`, `{{compliance_summary}}`, `{{stack_be_summary}}`/`{{stack_fe_summary}}`, `{{has_ddd}}`, `{{has_ms_boundary}}`, `{{has_compliance}}`, `{{has_design_skill}}`/`{{design_skill}}`/`{{design_skill_path}}`, `{{has_agentdev}}` (true iff `agentdev` ∈ resolved `skills.roles` — same "config-truthy" pattern as `has_design_skill`, used by *other* role templates — reviewer/security/qa/sdet/lld — to conditionally include agentic-AI content; `agentdev`'s own template never needs it, since the file only renders at all when the role is active), `{{output_contract}}` (inlined body of `_output-contract.md` when `persona.output_style == "terse"`, else empty), `{{persona_traits}}` (always the inlined body of `_persona-traits.md`), `{{specialization}}` (always the inlined body of `_specialization.md`, resolved with the same project vars — turns each role into THIS project's expert, grounded in existing lighthouse files; no new KB artifact), `{{scope_floor}}` (inlined body of `_scope-floor.md` when `conventions.scope_floor.enabled != false` **and** the role is one of `bedev`/`fedev`/`fsdev`/`data`/`devops`/`agentdev`; else empty — with `{{scope_floor_max_files}}` / `{{scope_floor_max_loc}}` resolved from `conventions.scope_floor.max_files` / `.max_loc`, defaults `1` / `25`), `{{destructive_ops_guardrail}}` (inlined body of `_destructive-ops-guardrail.md` when `conventions.destructive_ops_guardrail.enabled != false` **and** the role is one of `bedev`/`fedev`/`fsdev`/`data`/`devops`/`security`/`agentdev`/`sre`; else empty), `{{focus_ref}}` (always the inlined body of `_focus-ref.md`, injected into Workflow §Stage 1 of every **acting** role — `bedev`/`fedev`/`fsdev`/`data`/`devops`/`security`/`agentdev` — per `playbooks/prompt-structure.md`'s Level 3 FOCUS→STAGES contract; empty/omitted for pure-artifact roles that keep their own workflow shape).
   - *`{{lib_path}}` resolution* (runtime-safe — no tool reads `_aisdlc-lib/` as a workspace-relative path — **and always workspace-relative, never absolute or user-specific**, because generated skills are committed and shared like any other source file: they must work byte-for-byte on a teammate's clone or CI runner, not just the machine that ran `aisdlc-generate`):
     1. `agents.config.yaml.lib_path` if explicitly set — MUST be workspace-relative (e.g. `.aisdlc/lib`, `vendor/aisdlc-lib`). Reject/normalize if it's absolute or starts with `~`; report the config bug rather than emitting a machine-specific path.
     2. `<workspace>/.aisdlc/lib` if it exists (vendored copy) — emitted as the relative string `.aisdlc/lib`.
     3. Neither exists: **vendor it** — copy (not symlink) the kit's `lib/` tree into `<workspace>/.aisdlc/lib` this run, then resolve to `.aisdlc/lib` as in step 2. This is what keeps the reference relative and portable instead of pointing at the installing user's `~/.claude/skills/_aisdlc-lib`.
     4. If vendoring is genuinely not possible (e.g. read-only workspace): inline the referenced playbook's checklist instead of emitting a dangling or absolute reference, and note it in the summary.
     5. **Never** emit `~/.claude/skills/_aisdlc-lib`, `$HOME/...`, or any other absolute filesystem path in a generated file — that path only exists on the machine that ran `install.sh` and breaks for every other user/clone/CI runner.
   - *Looked up from KB* — `{{be_anti_patterns}}`/`{{fe_anti_patterns}}`/`{{data_anti_patterns}}`/`{{devops_anti_patterns}}`/`{{security_anti_patterns}}`/`{{agentic_anti_patterns}}` (from `gaps.md`, by category — `Agentic-AI` is a category alongside Architecture/Service-level/Frontend/Data/Infra-DevOps/Security/Compliance — **cap at top 10 open S1/S2 rows per category**, ordered S1 then S2 then id; omit S3 and closed/waived; if more exist, append one line `… (see gaps.md for N more)`), `{{waivers}}`, `{{observability_summary}}`, `{{be_conventions}}`/`{{fe_conventions}}`/`{{agentic_conventions}}` (from `<kb>/conventions.md` **Established** rows filtered by relevant category, when `conventions.pattern_learning.enabled != false`; falls back to raw per-service tech-spec §12 text when `conventions.md` is absent or the feature is disabled — cap at top 10, ordered by service-count desc then title), `{{reviewer_hard_blocks}}`/`{{reviewer_request_changes}}` (from S1/S2 gaps), `{{adr_impact_checklist}}`, `{{anti_patterns_for_lld}}` (top-N S1/S2 by service).
3. **Resolve conditionals:** `{{#has_ddd}}`, `{{#has_ms_boundary}}`, `{{#has_compliance}}`, `{{#has_design_skill}}`/`{{^has_design_skill}}`, `{{#has_agentdev}}`, `{{#stack_agentic_ai_multi_tenant_rag}}`, `{{#each <list>}}`.
4. **Empty-section hygiene.** After resolving `{{#each <list>}}`, if a section whose *only* body content was an empty `{{#each}}` (e.g. `## Project conventions` with zero `be_conventions` items), **omit the section header and the empty body entirely**. Never emit a bare `## …` with nothing under it — that is pure token tax on every invoke.
5. **Persona enforcement.** If `{{persona_name}}` appears anywhere (should never happen — persona is literal in every template), refuse that role and report the template bug.
6. **Normalize lib references.** Rewrite any literal `_aisdlc-lib/` prefix in the template body to `{{lib_path}}/`.
7. Verify no `{{` remains unresolved — a leftover placeholder is a template bug, not a soft warning.

The result of this phase is one **canonical rendered Markdown body per role**, held in memory — not yet written to any tool-specific path. Every target in Phase 2 starts from this same body.

### Phase 2 — Determine emit set & adapt per target

For each target in `agents.config.yaml.emit_targets`:
1. Read its emitter spec (`_aisdlc-lib/emitters/<target>.md`). `agents_md` has no dedicated spec of its own — it's the shared `AGENTS.md` (below) plus an optional `.agents/skills` mirror.
2. Compute the file list (per spec) and the role list (intersection of `skills.roles` and the target's role-applicability).
3. Mark render mode: **render** (`claude`, `cursor`, `copilot`, `antigravity`, `windsurf` — each wraps the Phase-1 body in its own frontmatter/location) or **mirror** (`codex`, `.agents/skills` — pure byte-for-byte copies of the `claude` render, never independently re-rendered).
4. Emit the shared `AGENTS.md` exactly once if any of `{cursor, agents_md, codex, antigravity, windsurf}` is selected.

| Aspect | Claude | Cursor | Copilot |
|---|---|---|---|
| File location | `.claude/skills/<role>/SKILL.md` | `.cursor/rules/10-<role>.mdc` + `.cursor/commands/<role>.md` | `.github/prompts/<role>.prompt.md` |
| Frontmatter | `name`, `description`, `author`, `version` (already in the role template's own frontmatter — pass through) | `description`, `globs`, `alwaysApply` | `mode`, `description` |
| Body | full Phase-1 body | Phase-1 body (rules variant: trimmed; command variant: full) | full Phase-1 body |
| Trigger | `/skill <role>` | auto-attach via globs OR `/<role>` | `/<role>` |

See each `_aisdlc-lib/emitters/<target>.md` for exact transformation rules. **No target gets bespoke placeholder-resolution logic** — Phase 1 is the only place content is computed; Phase 2 only wraps.

### Phase 3 — Conflict policy per file

For every output file:
1. Doesn't exist → safe to write.
2. Exists, sha256 matches `last-emit.json` → aisdlc-managed, unchanged by humans, safe to overwrite.
3. Exists, sha256 differs (hand-edited), OR no `last-emit.json` entry at all (first-time-emit conflict):
   - Archive current content to `<workspace>/.aisdlc/manual-edits/<file-flat-path>-<timestamp>`.
   - Show diff between current and would-be-emitted.
   - Ask: **Overwrite** / **Skip** (aisdlc no longer manages this file until re-aligned) / **Save as `.next`** / **Abort run**.

### Phase 4 — Frontmatter, `CLAUDE.md`/`AGENTS.md`, escaping, atomic write, snapshot

1. **Frontmatter per target** — exact YAML shapes for Cursor `.mdc` (`description`/`globs`/`alwaysApply`, globs from `agents.config.yaml.emit.cursor.globs.<role>` or emitter defaults), Cursor commands (no frontmatter, `# /<role> — <one-liner>` first line), Copilot prompts (`mode: agent`/`description`), Copilot global (`# <project_name> — Copilot instructions`), Claude (pass-through role-template frontmatter + prepend the generated-by header: `<!-- generated by aisdlc {{aisdlc_version}} — do not hand-edit; edit agents.config.yaml + re-run aisdlc-generate -->`).
2. **Render `CLAUDE.md` / `AGENTS.md`.** `AGENTS.md` is the canonical workspace orientation file (Cursor + Codex + Antigravity + Windsurf read this); `CLAUDE.md` is a near-copy with Claude-specific tweaks. Both contain: persona statement, project name/domain/arch styles, KB path (**`{{kb_path_relative}}`, never the absolute `kb_path`**), stack quick-glance, compliance regimes, skill directory with one-liners + `/role` invocation, "how to use this workspace with AI" pointer. `workspace_root` from `agents.config.yaml` is config-only — never rendered verbatim into either file (it's absolute and machine-specific; the file's own location on disk already is the workspace root, for whoever has it checked out).
3. **Escaping** when inlining KB content: escape `|` in table cells, backtick-wrap paths, `<br>`-separate multi-line cells (never break the table), preserve `gaps.md` row order, truncate long detail to ≤200 chars with `… (see gaps.md#<id>)`.
4. **Atomic write.** Write all approved files to `<workspace>/.aisdlc/staging/`, then move into place atomically. Roll back staging on any failure.
5. **Snapshot.** Update `<workspace>/.aisdlc/last-emit.json`:
   ```json
   {
     "aisdlc_version": "{{aisdlc_version}}",
     "generated_at": "<iso8601>",
     "agents_config_sha256": "<sha of agents.config.yaml>",
     "kb_content_sha256": "<sha of the concatenated lighthouse files aisdlc-refresh-skills checks>",
     "files": [ { "path": "CLAUDE.md", "sha256": "...", "size": 1234, "emitter": "claude" }, ... ]
   }
   ```
   `kb_content_sha256` is new in aisdlc 2.0.0 — it's what `aisdlc-refresh-skills` diffs against to decide whether a re-render is needed without re-running this whole skill speculatively.

### Phase 5 — Summary

```
aisdlc-generate complete.
KB scaffold: <skipped (already exists) | created — N files>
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

## Greenfield placeholder for `services/<svc>/tech-spec.md`

```
# {{service_name}} — Tech Spec

> Greenfield placeholder. aisdlc {{aisdlc_version}}.
> Fill in once code lands. Use `_aisdlc-lib/templates/tech-spec.md.tmpl` as the structure.
> When code arrives, run `/aisdlc-refresh-kb` to auto-populate.
```

## Hard rules

1. **One canonical render, tool-neutral.** Phase 1 computes content once; every target (Claude included) only wraps in Phase 2. No target gets special placeholder-resolution treatment.
2. **KB scaffold is idempotent and additive-only.** Never delete; never re-litigate an existing KB tree.
3. **Hand-edit safety.** Never silently overwrite; always archive manual diffs.
4. **Atomic write.** All-or-nothing per phase.
5. **Snapshot every run.** `last-emit.json` is the source of truth for "what aisdlc owns" and what `aisdlc-refresh-skills` diffs against.
6. **Persona literal.** Verify `Gomzy the CTO > <specialization>` in every emitted role file.
7. **Dry-run first; explicit confirm before any destructive write.**
8. **No absolute or user-specific paths in any emitted file.** Every path written into `SKILL.md`/`.mdc`/`.prompt.md`/`AGENTS.md`/`CLAUDE.md` content — `{{lib_path}}`, `{{kb_path_relative}}`, `{{design_skill_path}}`, anything path-shaped — must be workspace-relative so the file is byte-identical and functional on any clone, any user's machine, and CI. Treat this the same as any other shared-codebase artifact: nothing machine-specific (`~`, `$HOME`, `/Users/...`, `/home/...`, absolute drive letters) ever lands in a committed file. Fix at the source (vendor, don't reference an install-time absolute path) rather than warning and emitting it anyway.

## Failure modes

| Failure | Detection | Recovery |
|---|---|---|
| Template missing in BOTH `<kb>/templates/` and `_aisdlc-lib/` | Phase 0 / any render | Abort; report which template; suggest re-install or add KB override |
| KB template override has unresolved/invalid placeholders | render time | Report the bad placeholder + path; team owns the override, do not silently fall back |
| Category B doc has a leftover `{{ }}` after Phase 0 render | Phase 0 | Config field missing/null; report which field; insert `<!-- TODO: set X -->` instead of failing silently |
| `{{persona_name}}` in a template | Phase 1 | Refuse; report template bug |
| Unresolved `{{ }}` after Phase 1 | Phase 1 | Refuse that role; report which placeholder |
| Role requested but not applicable to arch styles | Phase 1 | Warn; ask user to confirm or remove from `skills.roles` |
| Cursor `globs:` missing for a role | Phase 4 | Use emitter default; warn |
| `last-emit.json` missing entirely | Phase 3 | Treat all existing files as first-time-emit conflicts |
| Atomic write fails partway | Phase 4 | Roll back staging; report state; do NOT update `last-emit.json` |
| `agents.config.yaml.lib_path` set to an absolute path (or `~/...`) | Phase 1 `{{lib_path}}` resolution | Do not emit it verbatim; warn, fall back to vendoring `.aisdlc/lib`, and suggest the user fix the config field |
| Workspace read-only, vendoring `.aisdlc/lib` fails | Phase 1 `{{lib_path}}` resolution | Do not fall back to an absolute path; inline the referenced checklist instead and note it in the summary |
| Any absolute/home path (`/Users/…`, `/home/…`, `~/…`, `C:\…`) about to be written into a committed file | Phase 4 escaping/write | Abort that file's write; report the offending placeholder — this is a template/resolution bug, not a soft warning |

## Idempotency

Same `agents.config.yaml` + same KB → byte-identical output for every target, every run. `agents_config_sha256` + `kb_content_sha256` in `last-emit.json` are the proof.

## Done-ness

- [ ] Phase 0: KB tree exists (created this run or already present).
- [ ] Phase 1: every applicable role rendered once, no unresolved placeholders.
- [ ] Phase 2–4: every target in `emit_targets` covered; `CLAUDE.md` + `AGENTS.md` rendered; frontmatter spec honored per target.
- [ ] Hand-edits archived; user choices honored.
- [ ] `last-emit.json` updated (including `kb_content_sha256`).
- [ ] Summary printed.
