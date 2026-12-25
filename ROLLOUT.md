# KBAS kit — Rollout, Versioning & Adoption

> Author: Gautam V · Current release: see repo-root `VERSION`

This document covers **how aisdlc itself is shipped, versioned, and adopted** by any team or project. Treat it as the operating manual for the prompt-set, the lib, and the install path. Any user-visible behavior change MUST be reflected here before release.

## 1. SemVer policy

aisdlc follows SemVer with a clear surface-area definition.

### 1.1 What is the public surface?

| Surface | Public? | Stability |
|---|---|---|
| `agents.config.yaml` schema fields | Public | SemVer-tracked |
| `lib/templates/*.md.tmpl` placeholders | Public | SemVer-tracked |
| `lib/role-skills/*.md.tmpl` placeholders | Public | SemVer-tracked |
| Persona literal (`Gomzy the CTO > <specialization>`) | Public | Pinned forever |
| Slash command names (`/adr`, `/lld`, etc.) | Public | SemVer-tracked |
| Pinned subagent prompt body in `kbas-discover` | Public | SemVer-tracked |
| Emitted file paths (`.claude/skills/...`, `.cursor/rules/...`, etc.) | Public | SemVer-tracked |
| ORBIT / SPARK section headers (`## Purpose`, `## Inputs`, `## Hard rules`, etc. — see `lib/playbooks/prompt-structure.md`) | Public | SemVer-tracked |
| `lib/playbooks/*.md` content | Internal | Free to evolve |
| Question wording in `lib/questions.yaml` | Internal | Free to evolve (ids stable) |
| Question ids in `lib/questions.yaml` | Public | SemVer-tracked |

### 1.2 What counts as a breaking change?

- Removing a schema field or making it stricter (enum narrowing, format tightening, required-list growth).
- Renaming a placeholder in a published template.
- Renaming a slash command.
- Renaming an emitted file path.
- Renaming a required ORBIT/SPARK section header (e.g. `## Purpose` → `## Objective`) — `scripts/lint-prompt-structure.sh` would then need updating too.
- Removing a question id used by emitters or templates.
- Changing the persona literal.
- Removing or renaming a meta-skill (`kbas-onboard`, etc.).

### 1.3 What is non-breaking?

- Adding a schema field (with a sensible default).
- Adding a placeholder.
- Adding a slash command.
- Adding a meta-skill.
- Adding question ids.
- Adding a playbook.
- Adding a stack-family pitfall file.
- Wording / phrasing changes that preserve behavior.

### 1.4 Release cadence

- **Patch (`1.0.x`)** — phrasing, typos, playbook depth, new pitfall files. Monthly or as-ready.
- **Minor (`1.x.0`)** — additive schema fields, new meta-skills, new role roles, new emitters. Quarterly target.
- **Major (`x.0.0`)** — breaking schema or path changes. Annual target. Requires migration script.

## 2. Versioning files

The KBAS kit release version has a **single source of truth: the repo-root `VERSION` file**. The changelog in §12 mirrors it. Static library content (playbooks, templates, emitters, arch-styles) carries **no** release stamp — only an author line — so a release bump never touches them.

A project pins the release it speaks via `kbas_version` in its `agents.config.yaml` (copied from `VERSION` at onboard time). Per-component SemVer still lives in skill/template frontmatter (`version:`), independent of the release number.

| File | Version field |
|---|---|
| `VERSION` (repo root) | the aisdlc release number — canonical |
| `agents.config.yaml` | `kbas_version` (project's pinned release) |
| Claude `SKILL.md` | `version:` frontmatter (per-component SemVer) + generated-by header carries `kbas_version` |
| Snapshot manifests | `kbas_version` in JSON |
| KB templates / playbooks / emitters | author line only — no release stamp |

When aisdlc bumps, `kbas-generate` rewrites the `kbas_version`-bearing stamps; the diffs are expected and are not considered hand-edits.

## 3. Breaking-change protocol

### 3.1 Before merging a breaking change

1. Open an ADR-style issue in the aisdlc repo: rationale, blast radius, migration path.
2. Bump the **next-major** changelog with the breaking item.
3. Write or update the **migration script** at `lib/migrations/<from-version>-to-<to-version>.md`.
4. Update this `ROLLOUT.md` to add the version row.

### 3.2 Migration script contract

A migration script is a Markdown document (humans run it; later versions may auto-execute). Required sections:

- **Affected projects** — how a project knows whether it's affected.
- **Detection command** — a one-liner that says "yes, you need to migrate".
- **Pre-migration checks** — lighthouse files, snapshots, manual edits.
- **Migration steps** — exact, ordered, idempotent.
- **Verification** — how to know the migration succeeded.
- **Rollback** — how to revert if it doesn't.

### 3.3 Project-side: handling a major bump

Every onboarded project pins its `kbas_version`. Bumping is opt-in — via the `kbas-upgrade` **skill**, not a separate CLI (aisdlc has no compiled binary; every operation, including upgrading itself, is a prompt-set skill like any other):

```
# inside project workspace
git diff agents.config.yaml          # confirm no local drift
$ /kbas-refresh-kb                 # run on current version first; verify clean
$ /kbas-upgrade                    # detects version gap, runs migrations/1.x-to-2.0.0.md, migrates config, bumps kbas_version
$ /kbas-refresh-skills             # verify generated prompts still match expectations
```

Until `/kbas-upgrade` runs, the project keeps using the older `_kbas-lib/` (pinned via the `install.sh` symlink target).

> Prior to `kbas-upgrade` existing (pre-2.0.0), this section described a CLI command (`aisdlc upgrade --to X`) that was never actually implemented — projects had no dedicated way to adopt a new kit release and were routed through `aisdlc-refresh` instead. `kbas-upgrade` (2.0.0) is the first real implementation of this flow.

### 2.1 Git release tags

Release tags follow repo-root `VERSION`. Create or repair tags with:

```bash
./scripts/tag-releases.sh        # local
./scripts/tag-releases.sh --push # publish to GitHub
```

Tags `v1.0.0`–`v1.2.0` on the initial commit are **retroactive** (repo extracted from a monorepo with one commit). Tag `v$(cat VERSION)` should point at the commit that contains that release — re-run the script after merging release changes. See [`CONTRIBUTING.md`](CONTRIBUTING.md).

## 4. Distribution model

### 4.1 The canonical `aisdlc` repo

This open-source repo is the canonical home. Fork or clone it to your org if needed:

```bash
git clone https://github.com/ai-kbos/kbas-kit.git ~/kbas-kit
cd ~/kbas-kit
git checkout v$(cat VERSION)   # pin to a release tag
./install.sh
```

Layout:

```
aisdlc/
├── README.md
├── ROLLOUT.md                       (this file)
├── persona.md
├── install.sh
├── prompt-set/                      (meta-skills)
└── lib/
    ├── schema/
    ├── templates/
    ├── role-skills/
    ├── emitters/
    ├── playbooks/
    └── arch-styles.md
```

### 4.2 Per-developer install

```bash
git clone https://github.com/ai-kbos/kbas-kit.git ~/kbas-kit
cd ~/kbas-kit
./install.sh
```

`install.sh` symlinks `prompt-set/kbas-*` and `aisdlc-guide` into `~/.claude/skills/`. After this, every workspace can invoke `/aisdlc-guide` or `/kbas-onboard`.

### 4.2.1 Kit clone sync (maintainers)

After `git pull` in the kit repo (no `agents.config.yaml` here):

```bash
./scripts/kit-sync.sh   # install.sh + linters (+ hygiene when present)
```

Onboarded **projects** still run `/kbas-upgrade` to bump `kbas_version` — kit-sync does not mutate project config.

### 4.3 Per-workspace install

A project workspace pulls only what it needs:

- `agents.config.yaml` — generated by `kbas-onboard`.
- `_kbas-lib/` — symlinked or copied from the local clone, depending on team policy.
- Emitted files (Claude / Cursor / Copilot) under the workspace root.

Two policies:

- **Symlink** (recommended): `<workspace>/_kbas-lib` → `~/aisdlc/lib`. Keeps the workspace lean; updates flow when the user pulls aisdlc.
- **Copy** (for offline / locked environments): `<workspace>/_kbas-lib/` is a copy. `aisdlc upgrade` syncs.

`agents.config.yaml → kbas_version` is the **lock**. Symlinking does not auto-upgrade — `aisdlc upgrade` does.

### 4.4 Per-org enforcement (optional)

Larger orgs can publish:

- A signed tarball per release (`aisdlc-1.0.0.tgz`).
- A homebrew tap or apt/yum package.
- A GitHub release with checksums.
- A Docker image carrying `aisdlc` + the meta-skills (for CI use).

## 5. CI for aisdlc itself

The aisdlc repo's CI MUST run on every PR:

- **Schema lint:** `agents.config.schema.json` parses cleanly.
- **Template lint:** every `*.md.tmpl` has matching `{{...}}` openers / closers; no `{{persona_name}}`. Run `node scripts/lint-templates.mjs` (fails on literal `_kbas-lib/`, duplicate playbook-list numbering, empty placeholders).
- **Prompt structure lint:** `./scripts/lint-prompt-structure.sh` — every `prompt-set/*/SKILL.md` follows ORBIT, every `lib/role-skills/*.md.tmpl` follows SPARK, every acting role carries `{{focus_ref}}`. See `lib/playbooks/prompt-structure.md`.
- **Generate dry-run:** for each example in `examples/`, run `kbas-generate --dry-run` and assert the file plan matches a golden snapshot.
- **Idempotency check:** for the same example, run `kbas-generate --dry-run` twice; assert byte-identical output.
- **Persona lint:** grep every emitted file for `Gomzy the CTO > ` (literal); fail if missing.
- **Playbook reachable:** every `lib/role-skills/*.md.tmpl` references at least one playbook in `lib/playbooks/`.
- **Pitfall families covered:** every `stack.be_family` enum value has a matching `lib/playbooks/pitfalls/*.md`.

## 6. Project-side CI (recommended)

Add a workflow to every onboarded project:

```yaml
# .github/workflows/aisdlc.yml (example)
name: aisdlc
on:
  pull_request:
    paths:
      - '**'
jobs:
  refresh:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with: { fetch-depth: 0 }
      - name: aisdlc refresh-kb (dry-run)
        run: aisdlc refresh-kb --dry-run --fail-on-drift
      - name: aisdlc generate (dry-run)
        run: aisdlc generate --dry-run --fail-on-drift
```

`--fail-on-drift` causes CI to fail if:
- Tech-specs don't reflect current code.
- Lighthouse files (`ddd.md`, `ms-boundary.md`, `gaps.md`) are stale.
- Emitted Cursor / Claude / Copilot files don't match what `kbas-generate` would produce.

This forces the team to either run `kbas-refresh-kb` (content stale) / `kbas-refresh-skills` (prompts stale) or open an ADR for the drift.

## 7. Adoption playbook (per project)

Use this as the runbook when adopting aisdlc on a new project.

**Recommendation:** Run `/kbas-onboard` with your **architect or tech lead present**. They answer the Question Bank; onboarding produces the canonical config and KB from those decisions.

### 7.1 Pre-adoption (1 day)

- [ ] Decide `kb_path` location (sibling repo recommended).
- [ ] Pick `arch.styles` (multi-select OK).
- [ ] Identify the team(s) and on-call schedule(s).
- [ ] Identify compliance regimes in scope.
- [ ] Confirm tool targets (`claude` / `cursor` / `copilot`).
- [ ] Confirm `coverage_target` and `review_strictness`.
- [ ] If brownfield: enumerate the repos / packages.
- [ ] If brownfield: list pre-existing AI rule files (`CLAUDE.md`, `.cursor/rules/*.mdc`, etc.).

### 7.2 Adoption day (≤ 1 day)

1. Install aisdlc per §4.2.
2. From workspace root, run `/kbas-migrate` if pre-existing AI files exist.
3. Run `/kbas-onboard`.
4. Walk the question bank; confirm pre-fills.
5. Approve the file plan.
6. Let the chained pipeline run (onboard → discover → discover-infra → synthesize → generate).
7. Review the summary.
8. Commit `<kb_path>/` first, then commit workspace changes.

### 7.3 First week

- [ ] Open the top 3 ADRs from `gaps.md`.
- [ ] Open the first LLD for an in-flight feature.
- [ ] Run `/kbas-refresh-kb` after the first non-trivial PR; verify it captured drift.
- [ ] Walk the team through `/skill reviewer` on a real PR.

### 7.4 First month

- [ ] Wire CI (§6).
- [ ] Schedule weekly `kbas-refresh-kb` (cron or human-driven); run `kbas-refresh-skills` whenever it reports KB content changed.
- [ ] Decommission pre-aisdlc AI rule files (the migrate run captured what mattered).

## 8. Per-project pinning

`agents.config.yaml → kbas_version` is the source of truth for which aisdlc the project speaks. The emitted files carry the same version stamp.

If a developer has `aisdlc 1.2.0` installed locally but the project pins `1.0.0`:

- Their local meta-skills (from `~/.claude/skills/kbas-*`) are 1.2.0 but they use the project's `_kbas-lib` which is 1.0.0.
- The meta-skill detects the mismatch on read and asks: *"This project pins aisdlc 1.0.0 but you're invoking from 1.2.0. Use project version, or upgrade the project?"*
- Default: use project version (safe).
- Upgrade is opt-in via `aisdlc upgrade`.

## 9. Telemetry / opt-in usage signals

aisdlc emits **no telemetry** by default. There is no automatic signal back to any vendor endpoint.

Optional, opt-in signals (off by default):

- `agents.config.yaml.runtime.report_to: <url>` — emits a tiny JSON ping on `kbas-onboard` / `kbas-refresh-kb` / `kbas-refresh-skills` / `kbas-upgrade` completion: project name, version, services count, run duration. No code, no diffs, no PII.

This is gated behind explicit user opt-in during onboard.

## 10. Support model

- The aisdlc repo is the **single source of truth**. File issues / PRs there.
- Each onboarded project owns its own `agents.config.yaml`, `kb`, and emitted files.
- Cross-project conventions live in aisdlc itself (templates, playbooks, schema). Project-specific conventions live in `agents.config.yaml.standards` and `agents.config.yaml.persona.overrides`.

## 11. Decommissioning

A project can decommission aisdlc cleanly:

```bash
# from workspace
rm -rf .kbas/ .claude/skills/ .cursor/rules/0*-aisdlc*.mdc .cursor/commands/{adr,lld,bedev,fedev,fsdev,reviewer,devops,security,data}.md
rm -f .github/copilot-instructions.md .github/prompts/{adr,lld,bedev,fedev,fsdev,reviewer,devops,security,data}.prompt.md
rm -f CLAUDE.md AGENTS.md agents.config.yaml
# kb repo can be archived independently
```

The KB repo is decoupled by design — it can outlive an aisdlc decommission.

## 12. Versions

| Version | Date | Highlights | Migration |
|---|---|---|---|
| **1.0.0** | 2026-05-22 | Initial release. 10 meta-skills. 9 role skills. Question bank with 8 sections. 7 playbooks + 14 stack-family pitfalls. Schema with release / runbook / ownership / cost / SLO / NFR / observability / data conventions / security baseline / performance budgets. Claude / Cursor / Copilot emitters. **`.kbasignore`** (gitignore-compatible) for discovery / refresh path exclusion. | n/a |
| **1.1.0** | 2026-05-22 | **Full SDLC actor set**: +9 role skills (`ba`, `pm`, `tpm`, `arch`, `qa`, `sdet`, `sre`, `techwriter`, `scrum`). **Shared `artifact-quality.md`** playbook (8-dim rubric, role × dimension contract). **Waivers system** (`waivers.md` + schema `waivers[]` + LLD §16 + PR-checklist §0a + reviewer hard-block on missing/expired/laundered waivers). **Role packs** (`dev`/`delivery`/`quality`/`ops`/`arch`/`docs`/`full_sdlc`). 6 new artifact templates (PRD, PR-FAQ, cross-team plan, arch-spec, test-plan, runbook). Cursor globs for new roles. KB scaffold dirs added per enabled role. | additive (no migration) |
| **1.2.0** | 2026-05-22 | **Artifact id, no-duplicates, versioning**: new `playbooks/artifact-ids.md` (typed id schema `<TYPE>-NNNN`, atomic counter `<kb>/.kbas/counters.json`, duplicate-intent ASK script, in-place vs major-revision rules, `supersedes`/`superseded_by`, reconciliation algorithm). All 18 role templates updated: numbered-artifact roles (`adr`, `lld`, `ba`, `pm`, `tpm`, `arch`, `qa`, `sdet`, `sre`, `techwriter`, `scrum`) allocate `<TYPE>-NNNN` and run dup-intent ASK; dev-side roles (`bedev`, `fedev`, `fsdev`, `devops`, `data`, `security`) MUST cite numbered ids in PR descriptions. All artifact templates (`adr`, `lld`, `prd`, `pr-faq`, `cross-team-plan`, `arch-spec`, `test-plan`, `runbook`) now carry mandatory frontmatter (`id`, `type`, `artifact_version`, `status`, `supersedes`, `superseded_by`, `linked.*`). `aisdlc-scaffold-kb` initializes `counters.json` (greenfield) or reconciles (brownfield). `aisdlc-refresh` reconciles counters and surfaces versioning anomalies (broken supersession / silent duplicates). `reviewer` hard-blocks: vague references, missing frontmatter, silent duplicates, broken supersession chains, un-bumped `artifact_version` on material edit, singleton duplication. | additive (no migration; existing artifacts without `id` are tolerated until next edit, at which point allocate via `aisdlc-refresh` reconciliation) |

| **1.3.0** | 2026-06-11 | **Runtime correctness + reach.** (1) `fedev` design-quality stage… (9) `gherkin.feature.tmpl`. **Plus:** org-agnostic branding; single `VERSION` file; one-tool default; `engineering-standards.md`; optional `kbas-enforce`; **`aisdlc-guide`** router skill; greenfield architect guidance; open-source `CONTRIBUTING.md` + release tag script. | additive |
| **1.4.0** | 2026-07-06 | **Project health score.** New `playbooks/project-health.md`: Risk Index (severity-weighted, size-normalized `gaps.md` rollup) + Quality Index (aggregated from a new append-only `<kb>/.kbas/scorecards.jsonl` scorecard ledger, fed by `artifact-quality.md`'s existing hand-off step) + combined Health Grade (A–F), trended via `<kb>/.kbas/health-history.jsonl`. New `templates/health.md.tmpl`; `kbas-synthesize` always computes + renders `health.md` (Step 3.5); `aisdlc-refresh` surfaces Δrisk/Δquality/grade-transition in the refresh report and summary. `aisdlc-scaffold-kb` seeds both ledgers + `health.md` placeholder. New optional schema block `agents.config.yaml.quality.*` (severity weights, size normalization, blocker penalty, `block_below_grade` — off by default, never auto-gates). | additive (no migration; ledgers start empty, Quality Index reports `N/A` until scorecards accumulate) |
| **1.5.0** | 2026-07-06 | **Code best practices externalized to the KB.** `engineering-standards.md` split in two: the kit playbook now holds only universal gate mechanics + reviewer verdict logic; the actual values (branch naming, commit convention, lint tool, coverage target, OWASP-subset, PR checklist contract) move to a new **`<kb>/templates/engineering-standards.md`** — rendered once at scaffold time from `templates/engineering-standards.md.tmpl` (fully resolved from `conventions.*` / `security_baseline.*` / `compliance.regimes`), then 100% team-owned, same override model as `pr-review-checklist.md`. Documented as a new "Category B: standing policy docs" class in `aisdlc-scaffold-kb`'s Template resolution (vs "Category A: per-instance templates" for adr/lld/etc.). Every dev/reviewer role skill (`bedev`, `fedev`, `fsdev`, `devops`, `security`, `data`, `qa`, `reviewer`) now lists the KB file as a lighthouse file read every time; `kbas-enforce` generates CI/git gates from it instead of the kit default. Brownfield migrated standards (`agents.config.yaml.standards.*`) are appended to the rendered file for reconciliation instead of being silently dropped. | additive (no migration; existing projects get the KB file seeded on next `aisdlc-scaffold-kb` run without overwriting anything) |
| **2.0.0** | 2026-07-06 | **Meta-skill naming overhaul — breaking.** The 1.x prompt-set had three confusing/overlapping clusters (per an explicit naming audit): (1) `aisdlc-scaffold-kb` + `aisdlc-scaffold-skills` + `aisdlc-emit` all meant "render tool-specific output from canonical source," with `scaffold-skills` secretly Claude-only and `emit` covering every other tool — **merged into one skill, `kbas-generate`**, where Claude is now just one target among equals (fixes a small tech-agnosticism smell along with the naming). (2) `aisdlc-refresh` silently did two unrelated jobs (re-sync KB content vs. decide whether to re-render prompts) under one name that also got confused with "upgrade to a new aisdlc version" — **split into `kbas-refresh-kb`** (KB content only) **and `kbas-refresh-skills`** (generated prompts only, delegates to `kbas-generate`). (3) **New `kbas-upgrade` skill** — fulfills the `aisdlc upgrade --to X` flow `ROLLOUT.md` §3.3 had documented since 1.x but never implemented: detects the kit-version gap, runs `lib/migrations/*.md` for major boundaries, migrates `agents.config.yaml` schema/defaults, seeds new KB templates, bumps `kbas_version`. `kbas-migrate` keeps its 1.x meaning (import legacy CLAUDE.md/.cursorrules/copilot-instructions) — deliberately **not** renamed, so "migrate" and "upgrade" no longer collide. `kbas-add-service` gained a **physical repo-scaffolding step** for greenfield services whose path doesn't exist yet (ASK-first: minimal manifest / README-only / user-given generator command / skip) — previously it only ever wrote KB documentation about a service that might not exist anywhere on disk; the same capability was added to `kbas-onboard`'s greenfield handling. `aisdlc-guide`'s routing table rewritten for the new roster. Net meta-skill count unchanged (12 → 12): removed `scaffold-kb`, `scaffold-skills`, `emit`, `refresh`; added `generate`, `refresh-kb`, `refresh-skills`, `upgrade`. | **breaking** — renamed/removed meta-skills per §1.2. No `lib/migrations/1.x-to-2.0.0.md` was written: this rename ships before any external adopters, so the team decided the formal migration-script step in §3.1 didn't apply this once (documented here as the explicit exception). Any project on 1.x: re-run `install.sh`, then use the new names directly — `aisdlc-scaffold-kb`/`aisdlc-scaffold-skills`/`aisdlc-emit` → `kbas-generate`; `aisdlc-refresh` → `kbas-refresh-kb` + `kbas-refresh-skills`. |

| **2.1.0** | 2026-07-06 | **Agentic-AI support — new opt-in `agentdev` role.** Framework/model/vector-store agnostic by design: new optional `stack.agentic_ai.*` config block (`orchestration_framework`, `model_gateway`, `vector_store`, `eval_harness`, `session_state_store`, `prompt_storage`, `multi_tenant_rag`) drives a new `lib/role-skills/agentdev.md.tmpl` — covers agent/flow registration, model-gateway-only I/O, prompt-set versioning + rule-tier discipline, eval/golden-set gating, circuit breakers, RAG tenant isolation, cost/latency budgets, determinism pinning. New playbook `pitfalls/agentic-ai.md` (prompts-as-artifacts, model gateway, orchestration, RAG, eval/determinism, cost/observability, security/privacy anti-patterns + severity guide). New KB artifact `agent-boundary.md` (agent/model/RAG ownership, routing table, versioning policy) — **role-driven, not arch-style-driven**: emitted whenever `agentdev` ∈ `skills.roles`, independent of `arch.styles`, because agentic components can live inside any architecture. `agentdev` is opt-in only — not part of any role pack; not gated by arch style (applies to all). New tech-spec §19 (Agentic-AI surface, always checked by `kbas-discover` regardless of role config — evidence found with the role disabled becomes an Open Question suggesting the role). New gap category `Agentic-AI`. Conditional (`{{#has_agentdev}}`) additions to `reviewer` (hard blocks), `security` (prompt-injection / RAG-isolation / tool-validation section + hard rule), `qa`/`sdet` (golden-set eval convention), `lld` (§19 Agent & model design), `engineering-standards.md.tmpl` (§5a AI/Agent conventions). `project-health.md`'s Risk Index picks up `Agentic-AI` gap rows automatically (category-agnostic aggregation — no formula change needed). | additive (no migration; existing projects unaffected until a team explicitly adds `agentdev` to `skills.roles`) |
| **2.2.0** | 2026-07-09 | **Enterprise guardrails — scope floor, token ROI, stamp drift, CI linkage.** (1) New `playbooks/scope-floor.md` + `_scope-floor.md` partial: implementing roles (`bedev`/`fedev`/`fsdev`/`data`/`devops`) self-deflect below an objective floor (inverse of ask-vs-act); thresholds via `conventions.scope_floor.{enabled,max_files,max_loc}` (defaults on / 1 / 25) + Question Bank. (2) Tiered pre-flight Step 0.5 (T1 local vs T2 full) so lighthouse/playbook reads scale with task size. (3) Token hygiene: empty `{{#each}}` sections omitted at generate; anti-patterns capped top-10 S1/S2; all role templates use `{{lib_path}}/` (no literal `_kbas-lib/`); `scripts/lint-templates.mjs` gates PRs. (4) `<kb>/.kbas/usage-ledger.jsonl` + Efficiency Index in `project-health.md` / `health.md` (deflection rate, T1 share, tokens/artifact) — reported alongside Health Grade, not folded in; trended by `kbas-refresh-kb`. (5) `kbas-refresh-skills` on-disk `generated by kbas <ver>` stamp check — forces stale when stamp ≠ kit VERSION (catches 1.x emit leftovers). (6) `kbas-enforce` optional scope-floor-link CI gate: `trivial`/`hotfix` within floor bypasses LLD/ADR link; over-floor without link fails. | additive — see `lib/migrations/2.1.0-to-2.2.0.md` (schema defaults + empty usage-ledger; then `/kbas-refresh-skills`) |
| **2.3.0** | 2026-08-19 | **Prompt structure — ORBIT / SPARK / FOCUS.** New canonical spec `lib/playbooks/prompt-structure.md`: three fixed, lint-checked prompt shapes — **ORBIT** (Objective/Reads/Build/Items out/Terms) for all 12 `prompt-set/*/SKILL.md` meta-commands, **SPARK** (Style/Project context/Aim/Runbook/Keep honest) for all 19 `lib/role-skills/*.md.tmpl` role templates, **FOCUS→STAGES** for runtime scope-gathering (unchanged pre-flight/5-stage contract, now formally named and cross-referenced). New `_focus-ref.md` partial resolves to `{{focus_ref}}`, injected into Workflow Stage 1 of every acting role (`bedev`/`fedev`/`fsdev`/`devops`/`security`/`data`/`agentdev`) so the FOCUS pointer is generated, never hand-typed. All 12 meta-skills normalized to a uniform `## Purpose` header (previously a mix of `## Purpose` and bold `**Purpose:**` inline, or missing outright). New `scripts/lint-prompt-structure.sh`, wired into `CONTRIBUTING.md` and aisdlc's own CI (§5). `README.md` documents the format with a mapping table; `kb-readme.md.tmpl` and `claude-md.tmpl` explain it to end users. | additive (no migration; existing emitted skills keep working — next `kbas-generate` picks up the explicit `{{focus_ref}}` line) |
| **2.4.0** | 2026-09-13 | **Runtime safety + opt-in verification loops.** (1) `playbooks/destructive-ops-guardrail.md` + `_destructive-ops-guardrail.md` partial: acting roles (`bedev`/`fedev`/`fsdev`/`data`/`devops`/`security`/`agentdev`/`sre`) STOP and require `CONFIRM <resource> in <env>` before blast-radius commands; `conventions.destructive_ops_guardrail.enabled` (default true); cross-linked from `ask-vs-act.md` reversibility. (2) Opt-in `playbooks/live-verification.md` — QA exploratory live pass via configured tool; findings fold into `TP-NNNN`; `conventions.live_verification.*` (default off). (3) Opt-in `playbooks/second-opinion.md` — reviewer cross-model check on hard-blocks only; cannot silently downgrade a Block; `conventions.second_opinion.*` (default off / S1). (4) `kbas-enforce` optional post-deploy watch workflow (`kbas-post-deploy-watch.yml`); `release.post_deploy_watch.*` (default off); flag-only, no auto-rollback. (5) `kbas-synthesize` Step 7.5 emits deterministic `<kb>/.kbas/decisions-index.json`; `arch`/`adr` recall via tag overlap before drafting. (6) `scripts/render-diagrams.mjs` (optional Mermaid→SVG; no-op without mmdc); techwriter hand-off may invoke; `implement-stages` Stage 5 emits non-blocking stale tech-spec WARN. | additive — see `lib/migrations/2.3.0-to-2.4.0.md` |

| **3.4.1** | 2026-12-25 | **Copilot personal meta-skills (patch, LLD-0006, PR #10).** `install.sh` also links `prompt-set/*`, `_kbas-lib`, `_kbas-persona.md` into `~/.copilot/skills/` so `/kbas-onboard` and the other meta-skills work in GitHub Copilot Chat. Copilot linking is best-effort by default (a pre-existing non-symlink warns, never fails a Claude install or `npm i`); new `KBAS_TARGETS=claude,copilot` selects roots (listed roots are strict); new `./install.sh --uninstall` removes only links that point into the kit. Kit-root resolution also checks `~/.copilot/skills/_kbas-lib`. New hermetic `scripts/test-install.sh` in CI. No emitted-output, schema, or template change. | additive — reinstall kit (`kbas install`) |
| **3.4.0** | 2026-12-06 | **Shipped static maintainer dashboard (minor, LLD-0005).** New `lib/templates/dashboard.html.tmpl` (Category C — static vendored asset, one variable `{{lib_scripts_relative}}`, written **once** by `kbas-generate` Phase 0 / seeded once by `kbas-upgrade`, never re-rendered or diffed by any kit skill afterward) — every onboarded project now gets its own `<kb_path>/dashboard.html` reading `health.md`/`agents.config.yaml`/`gaps.md` client-side, zero build step. `health-rollups-core.mjs`/`minimal-yaml.mjs`/`quality-config-core.mjs` relocated `scripts/` → `lib/scripts/` so the dashboard's ES-module imports ride the existing `.kbas/lib` vendoring (`{{lib_path}}` resolution) instead of a kit-repo-only relative path. `kbas-kit/docs/index.html` confirmed kit-internal-only — never vendored; any kit-docs reference from generated output or the dashboard template now points at the hosted public URL. **No dependency on `kbas-kit-kb`** (that repo is `kbas-kit`'s own private/internal dogfooding KB only — zero reference to it anywhere in `package.json`, `lib/`, `prompt-set/`, `scripts/`, or `install.sh`; the npm package, CI, and this feature all ship standalone). Plus `chore(ci)`: `actions/checkout@v5` + `actions/setup-node@v5` for Node 24 Actions runners (incidental CI hygiene, folded into this same bump rather than left as a separate unmerged branch). `lib/migrations/3.3.0-to-3.4.0.md`. | additive — `/kbas-upgrade` (seeds `dashboard.html` if absent); `/kbas-generate` (Phase 0, new greenfield onboards) |
| **3.3.0** | 2026-12-01 | **Tiered quality/cost scorecard (minor, LLD-0004).** `quality.cost_estimate`/`quality.effort_baseline` schema (one blended $/1K-token rate + kit-default per-role minutes, zero config required); `usage-ledger.jsonl`/`scorecards.jsonl` gain optional `session_id`/`model`; every role hand-off now prints an Engineer block (token/time) and an Executive block (business language, rounded `~$N`/`~Xh Ym`, no fake precision); `health.md.tmpl` gains Task Rollup (per `session_id`) + Role ROI sections (render only when session data exists — zero-byte-diff guarantee on a project with none); new on-demand `value-report.md.tmpl`; reference CLI `scripts/health-rollups.mjs` (`--self-test`). `lib/migrations/3.2.0-to-3.3.0.md`. | additive — `/kbas-upgrade`; `/kbas-refresh-skills`; `/kbas-refresh-kb` |
| **3.2.0** | 2026-11-13 | **Consumer usage + kbas-cleanup + LLD epic split (minor).** `consumer-usage.md` + `lld-complexity-split.md` playbooks; new `/kbas-cleanup` meta-skill; LLD template/skill epic intake + ask-log + complexity split; role skills reference consumer-usage; `conventions.kb_staleness_days` schema default; enforcement hooks/PR template; `lib/migrations/3.1.6-to-3.2.0.md`. | additive — `./install.sh`; `/kbas-upgrade`; `/kbas-refresh-skills` |
| **3.1.6** | 2026-11-04 | **install.sh overhaul + skill/playbook hygiene.** Major rewrite of `install.sh` for reliability; `kbas-refresh-skills` + `kbas-upgrade` prompt fixes; `legacy-aisdlc-cleanup` playbook + script added. | additive — reinstall kit |
| **3.1.5** | 2026-11-04 | **npm tarball completeness + legacy upgrade.** Ship `ROLLOUT.md` in npm package; `npm-verify-pack` gates tarball before publish; remove erroneous self-dependency; `2.2.0-to-3.0.0` + `upgrade-kit-resolution` for `aisdlc_version` projects. | additive — `/kbas-upgrade`; reinstall kit |
| **3.1.0** | 2026-11-03 | **Prompt hygiene + single sources of truth.** Discover pinned prompt → `playbooks/discover-tech-spec-subagent.md`; synthesize Step 3.6 delegates to `project-conventions.md`; reviewer OWASP/triggers → `reviewer-artifact-gates.md` + `reviewer-request-changes-triggers.md` (lighthouse §5/§5a remains canonical). `{{conventions_lighthouse}}` partial — Established conventions read from `<kb>/conventions.md` at runtime when `pattern_learning` is on (no duplicated emit lists). `bedev`/`lld` workflow points at `implement-stages.md`; CI hygiene blocks stray `prompt-set/aisdlc-*` dirs. | additive — `lib/migrations/3.0.0-to-3.1.0.md`; `/kbas-refresh-skills` recommended |

| **3.0.0** | 2026-11-03 | **KBAS rebrand + open source (major).** Product name **KBAS** (Knowledge-base Agent Skills); GitHub repo **kbas-kit**. Meta-skills renamed `/aisdlc-*` → `/kbas-*` except router **`/aisdlc-guide`** (AI-SDLC entry). `_aisdlc-lib` → `_kbas-lib`; config pin `aisdlc_version` → `kbas_version`; KB metadata `<kb>/.aisdlc/` → `<kb>/.kbas/`; `.aisdlcignore` → `.kbasignore`. MIT `LICENSE`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, CI workflow, `scripts/kit-sync.sh`, `scripts/check-repo-hygiene.sh`, `kbas-upgrade` Step 0 (kit clone). | **breaking** — `lib/migrations/2.5.0-to-3.0.0.md`; then `/kbas-upgrade` + `/kbas-refresh-skills` |

| **2.5.0** | 2026-09-13 | **Learned project conventions — closing the "personalized once" gap.** `kbas-discover`'s §12 mining now explicitly separates code patterns (naming/structure/error-handling/testing) from doc patterns (README shape, docstring style) with mandatory evidence — no more vague "good style" rows. New `templates/conventions.md.tmpl` + `playbooks/project-conventions.md`: `kbas-synthesize` (Step 3.6) rolls every service's §12 into one deduped, project-wide `<kb>/conventions.md`, status-tagged **Established** (observed in ≥`conventions.pattern_learning.min_services_for_established`, default 2, services), **Candidate** (single-service), or **Declared** (also in `engineering-standards.md` — a reality cross-check, not a duplicate rulebook). `kbas-refresh-kb` diffs it every run — NEW / PROMOTED (Candidate→Established) / DRIFT (Established row losing support) / RETIRED — surfaced non-blocking in the refresh report, never auto-resolved. `{{be_conventions}}`/`{{fe_conventions}}`/`{{agentic_conventions}}` at `kbas-generate` time now resolve from `conventions.md` Established rows (falls back to raw per-service §12 text if disabled/absent) — so emitted skills reflect the *portfolio's* consistent pattern, not whichever service's tech-spec happened to be read. `conventions.md` added as a lighthouse file to `bedev`/`fedev`/`fsdev`/`data`/`devops`/`security`/`agentdev`/`techwriter`; `reviewer` gets a new universal request-changes trigger for an undocumented divergence from an Established row. New schema block `conventions.pattern_learning.{enabled, min_services_for_established}` (default on / 2) + Question Bank prompts. | additive (no migration; `conventions.md` starts as a placeholder, populated on first `kbas-synthesize`/`kbas-refresh-kb` run) |

(Append rows as releases ship.)
