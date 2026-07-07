---
name: aisdlc-onboard
description: Entry point. Onboards any project (greenfield or brownfield) into the AI-SDLC system. Asks the fixed Question Bank, writes agents.config.yaml, then chains discover (brownfield) → synthesize → aisdlc-generate (KB scaffold + every tool render, one pass). Greenfield services whose path doesn't exist yet get a physical repo scaffold too, not just KB documentation. Dry-run by default; explicit confirm before any destructive write.
author: Gautam V
version: 1.2.0
---

# Skill: aisdlc-onboard

**Persona:** **Gomzy the CTO > AI-SDLC Onboarding**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files.

**Recommendation:** Run with your **architect or tech lead present**. They answer the Question Bank; you confirm the file plan. Greenfield projects especially need architectural decisions captured up front.

## Purpose

Entry point for AI-SDLC adoption. Produces `agents.config.yaml` + `<project>-kb/`, then chains discover (brownfield) → synthesize → `aisdlc-generate` (KB scaffold + every tool render in one pass) for **one primary AI tool** (multi-tool only if explicitly requested).

## Inputs

- The user's invocation, run from a workspace.
- Fixed Question Bank: `_aisdlc-lib/questions.yaml`.
- Persona: `_aisdlc-persona.md` (literal `Gomzy the CTO > <specialization>`).
- Schema: `_aisdlc-lib/schema/agents.config.schema.json`.
- Arch-style emit matrix: `_aisdlc-lib/arch-styles.md`.

## Outputs

- `<workspace>/agents.config.yaml` (canonical source).
- `<kb_path>/` initialized as a git repo with the full tree (via chained `aisdlc-generate`, Phase 0).
- `<workspace>/CLAUDE.md` (via chained `aisdlc-generate`).
- `<workspace>/.claude/skills/<role>/SKILL.md` per role in `skills.roles` (via chained `aisdlc-generate`).
- Cursor + Copilot files per `emit_targets` (via chained `aisdlc-generate`).
- `<workspace>/.aisdlc/last-emit.json` snapshot.

## Pipeline (deterministic — same order every time)

### Step 1 — Detect

1. Read cwd; treat as workspace root unless user overrides.
2. List immediate children. Look for:
   - Existing `agents.config.yaml` → **stop and route to `aisdlc-guide`** (it will point to `aisdlc-refresh-kb` / `aisdlc-refresh-skills` / `aisdlc-upgrade` depending on what changed).
   - Existing `.git`, multiple sub-repos, monorepo manifests (`pnpm-workspace.yaml`, `turbo.json`, `nx.json`, `package.json` workspaces, `Cargo.toml` workspaces, `go.work`, `lerna.json`).
   - Manifest files per repo (`package.json`, `pyproject.toml`, `go.mod`, `Cargo.toml`, `build.gradle`, `pom.xml`, `*.csproj`, `Gemfile`, `composer.json`).
3. Look for existing AI-rule files: `CLAUDE.md`, `.cursor/rules/*.mdc`, `.cursorrules`, `.github/copilot-instructions.md`, `.github/prompts/*.prompt.md`, `AGENTS.md`.
4. **Detect primary AI tool** (pre-fill `primary_tool`):
   - `.cursor/` or `.cursorrules` present → `cursor`
   - `.claude/` or `CLAUDE.md` present → `claude`
   - `.github/copilot-instructions.md` present → `copilot`
   - `AGENTS.md` + `.codex/` → `codex`
   - `.windsurf/` → `windsurf`
   - `.antigravity/` → `antigravity`
   - None detected → ASK; recommend the tool the invoker is using now.
5. Pre-fill draft answers where confidence ≥ high. Mark medium/low as "needs confirmation".

### Step 2 — Ask (Question Bank, in order)

1. Load `_aisdlc-lib/questions.yaml`.
2. Walk sections in order. For each question:
   - Honor `when:` predicates (skip if false).
   - Show pre-fill from detection if applicable; ask the user to confirm or amend.
   - For multiline `text_multiline`, accept paste / heredoc.
   - For `multi`, allow free-form additions when "other" is one of the options.
3. The persona / installation question:
   - The persona is **literal**: `Gomzy the CTO > <specialization>`. Not configurable.
   - Only `persona.extra_specializations` and `persona.overrides` (additive) are project-overridable.
3a. **Dynamic expertise follow-ups (grounded, no defaults).** The fixed Question Bank is the floor, not the ceiling. After the fixed sections, if the domain/stack/compliance answers reveal expertise the emitted roles will need but the bank didn't capture, ASK targeted follow-ups — e.g. ranked quality attributes (what matters most: correctness vs latency vs cost), non-obvious domain rules, the one failure mode that must never happen, regulatory nuance beyond the regime enum. Rules: ask only what materially sharpens a role; never invent a default; capture answers into `persona.overrides` (additive) or the relevant config/KB field so `{{specialization}}` and role skills can cite them. Skip silently if the fixed answers already cover it.
4. **Tooling:** ask `primary_tool` (single). Recommend one tool; only populate `additional_tools` if user explicitly uses multiple. Merge into `emit_targets: [<primary>, ...additional]` (deduped) before writing config — never write `_`-prefixed keys.
5. Set `aisdlc_version` from the `VERSION` file in the aisdlc repo clone (sibling of `lib/` where `install.sh` lives).
6. **Greenfield:** persist `greenfield_nfr_targets` and `greenfield_team_topology` answers into `<kb>/README.md` during scaffold-kb (not into agents.config.yaml unless a schema field exists).

### Step 3 — Confirm scope (one-page summary)

Show the user a structured one-page recap:

```
PROJECT
  name           : <project_name>
  kind           : <greenfield | brownfield>
  domain         : <one-liner>
  workspace_root : <path>
  kb_path        : <path>

ARCH        styles=[...]; ubiquitous_language=<bool>
REPOS       layout=<...>; tool=<...>; count=<N>
STACK       langs=[...]; runtimes=[...]; pms=[...]; data=[...]; iac=[...]; ci=<...>
NFRs        avail=<...>; p95=<...> ms; p99=<...> ms; rto=<...>; rpo=<...>
COMPLIANCE  regimes=[...]
PERSONA     literal; extra_specializations=[...]; overrides=<one-liner or none>
EMIT        targets=[...]; roles=[...]
```

Ask: **"Anything to change before I write the canonical source?"**
Block until `looks good` or amend.

### Step 4 — Migration check (brownfield with detected lighthouse files)

If pre-existing AI-rule files were detected:
- Show the list.
- Ask: "Ingest them via `aisdlc-migrate` first? (recommended)"
- If yes → STOP this run and tell user to invoke `aisdlc-migrate`. Do not auto-chain (migrate has its own question flow that must stay clean).
- If no → continue, but log to `agents.config.yaml.discovery.ingest_paths` so the user knows the originals weren't captured.

### Step 5 — Validate + plan (DRY-RUN)

1. Build the in-memory `agents.config.yaml` object.
2. Validate against `_aisdlc-lib/schema/agents.config.schema.json`. On failure: report fields + reason; ask user to fix.
3. Compute the **file plan**:

   ```
   FILES TO CREATE (NN total)
     <workspace>/agents.config.yaml                               (NEW)
     <workspace>/.aisdlcignore                                    (NEW — from template)
     <repo-path>/                                                 (NEW — greenfield services whose path doesn't exist yet; see Step 5a)
     <kb_path>/                                                   (NEW git repo, via aisdlc-generate Phase 0)
     <kb_path>/README.md                                          (rendered)
     <kb_path>/templates/{adr,lld,pr-review-checklist,engineering-standards}.md*
     <kb_path>/services/<svc>/{tech-spec.md, lld/.gitkeep}        (× N services)
     <kb_path>/{ddd, ms-boundary, gaps, health, events, pipelines}.md   (per arch matrix)
     <kb_path>/infra/.gitkeep
     <kb_path>/runbooks/.gitkeep
     <workspace>/.claude/skills/<role>/SKILL.md                   (× N roles, via aisdlc-generate)
     <workspace>/.cursor/rules/*.mdc                              (via aisdlc-generate)
     <workspace>/.cursor/commands/<role>.md                       (via aisdlc-generate)
     <workspace>/.github/copilot-instructions.md                  (via aisdlc-generate)
     <workspace>/.github/prompts/<role>.prompt.md                 (via aisdlc-generate)
     <workspace>/CLAUDE.md                                        (via aisdlc-generate)
     <workspace>/.aisdlc/last-emit.json                           (via aisdlc-generate)

   CHAINED PROMPTS THAT WILL RUN
     1. aisdlc-discover            (brownfield only)
     2. aisdlc-discover-infra      (brownfield only)
     3. aisdlc-synthesize
     4. aisdlc-generate            (KB scaffold + every configured tool render, one pass)
   ```

4. Show the plan. Ask: **"Apply this plan? (y/n)"**

### Step 5a — Greenfield repo scaffold (paths that don't exist yet)

For every entry in `repos.list` where `kind == greenfield` and `path` doesn't exist on disk yet, run the same ASK-first physical-scaffold flow as `aisdlc-add-service` Step 3a (empty folder + minimal manifest / README-only / user-given generator command / skip-for-now). Onboarding a greenfield project should not leave the team with KB documentation for services that don't exist anywhere on disk — but it also never assumes a framework without asking.

### Step 6 — Apply (only after explicit confirm)

In order:

1. Write `<workspace>/agents.config.yaml` (includes `discovery.ignore` defaults).
2. Render `<workspace>/.aisdlcignore` from `_aisdlc-lib/templates/aisdlcignore.tmpl` + user's `discovery.ignore.extra_patterns` (append as extra lines). If file exists, diff-and-confirm.
3. Run Step 5a for any greenfield repo whose path doesn't exist yet.
4. If brownfield:
   - Run `aisdlc-discover` (parallel subagents per repo).
   - Run `aisdlc-discover-infra`.
5. Run `aisdlc-synthesize`.
6. Run `aisdlc-generate` — this creates `<kb_path>/` (Phase 0, since it doesn't exist yet) AND renders every configured tool target (Phase 1+) in the same pass.
7. `aisdlc-generate` writes `<workspace>/.aisdlc/last-emit.json` as part of its own Phase 4.

### Step 7 — Summary

```
aisdlc onboarding complete.
agents.config.yaml: <path>
KB repo: <kb_path>
Tech-specs: <N> services
Anti-patterns surfaced: S1=<a> S2=<b> S3=<c>
Open questions: <q>
Tool targets emitted: <list>

Next steps:
  - Greenfield:    Open `<kb>/services/<svc>/lld/` and run `/lld` for the first feature.
  - Brownfield:    Pick the first row from `<kb>/gaps.md` and run `/adr` to draft the closing ADR.
  - Both:          Commit the KB repo first, then push the workspace changes.
  - Optional:      Run `/aisdlc-enforce` to add PR template, hooks, and CI gates.
```

## Failure modes & recovery

| Failure | Detection | Recovery |
|---|---|---|
| `agents.config.yaml` already exists | Step 1 | Refuse; suggest `aisdlc-refresh-kb` / `aisdlc-refresh-skills` / `aisdlc-upgrade` depending on intent |
| Schema validation fails | Step 5 | Show field errors; ask to fix; do not write |
| User refuses Step 5 confirm | Step 5 | Save draft to `.aisdlc/draft-config.yaml`; tell user how to resume |
| `git init` fails on `<kb_path>` | Step 6 | Show error; do not proceed; clean up partial files |
| One chained prompt fails | Step 6 | Stop pipeline; report which prompt failed; list completed steps; provide restart instruction |
| Disk full / permission denied | Any write | Abort; clean up the staging dir; report |

## Idempotency

The skill is **not** idempotent across full runs because `agents.config.yaml` already-exists triggers refusal. That's intentional — onboarding is a one-time event per workspace. Subsequent changes flow through `aisdlc-refresh-kb` / `aisdlc-refresh-skills` (content drift), `aisdlc-upgrade` (new kit release), `aisdlc-add-service` (new repo), or `aisdlc-migrate` (legacy rule import).

The internal Step 5 *plan computation* IS idempotent: same answers → byte-identical plan.

## Hard rules

1. **Ask, don't assume.** Every question in `questions.yaml` is a contract. Don't skip; don't reword.
2. **Dry-run first.** Always show the file plan and require explicit confirm.
3. **Don't run on a workspace that already has `agents.config.yaml`.** Suggest `aisdlc-refresh-kb`, `aisdlc-refresh-skills`, or `aisdlc-upgrade`.
4. **Don't overwrite existing AI-rule files** without going through `aisdlc-migrate`.
5. **Same questions, same order, every project.** This is what stops drift.
6. **Persona is the literal `Gomzy the CTO > <specialization>`.** Not configurable.
7. **Atomic write.** Either every chained step succeeds, or the workspace is rolled back to pre-onboard state via the `.aisdlc/staging` snapshot.

## When NOT to use this skill

- Refreshing KB content on an already-onboarded project → use `aisdlc-refresh-kb`.
- Re-syncing generated skill/rule files → use `aisdlc-refresh-skills`.
- Adopting a newer aisdlc kit release → use `aisdlc-upgrade`.
- Adding a new service to an onboarded project → use `aisdlc-add-service`.
- Importing pre-existing rules into a new onboarding → use `aisdlc-migrate` (this skill hands off).

## Done-ness

- [ ] `agents.config.yaml` schema-valid.
- [ ] Greenfield repos with no existing path physically scaffolded (or explicitly skipped per user choice).
- [ ] If brownfield: tech-specs, infra landscape, gaps populated.
- [ ] Synthesize ran (ddd / boundary / gaps / health emitted per arch matrix).
- [ ] `aisdlc-generate` ran: `<kb>/` initialized AND every configured tool target rendered (Claude / Cursor / Copilot / AGENTS.md per `emit_targets`).
- [ ] `last-emit.json` snapshot written.
- [ ] User saw + confirmed the file plan before any write.
- [ ] Summary shown; next steps printed.
