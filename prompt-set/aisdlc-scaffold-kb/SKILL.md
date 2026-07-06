---
name: aisdlc-scaffold-kb
description: Creates the <project>-kb/ tree (README, dirs, templates, conditional arch-style files, health ledgers) based on agents.config.yaml. Idempotent; safe to re-run. Dry-run by default.
author: Gautam V
version: 1.2.0
---

# Skill: aisdlc-scaffold-kb

**Persona:** **Gomzy the CTO > KB Scaffolding**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files. Idempotent.

## Inputs

- `<workspace>/agents.config.yaml` (must exist).
- `_aisdlc-lib/templates/kb-readme.md.tmpl`
- `_aisdlc-lib/templates/{adr,lld,gaps,health,pr-review-checklist}.md.tmpl`
- `_aisdlc-lib/arch-styles.md` (emit matrix)

## Outputs

```
<kb_path>/
├── README.md                          ← rendered from kb-readme.md.tmpl
├── .gitignore                         ← starter
├── adr/.gitkeep
├── services/
│   └── <svc>/
│       ├── tech-spec.md (placeholder if greenfield, else discover-driven)
│       └── lld/.gitkeep
├── infra/.gitkeep
├── runbooks/.gitkeep
├── prd/.gitkeep                       ← if `ba` enabled
├── pm/.gitkeep                        ← if `pm` enabled
├── tpm/.gitkeep                       ← if `tpm` enabled
├── arch/.gitkeep                      ← if `arch` enabled
├── qa/.gitkeep                        ← if `qa` enabled
├── docs/{dev,user}/.gitkeep           ← if `techwriter` enabled
├── scrum/.gitkeep                     ← if `scrum` enabled
├── .aisdlc/
│   ├── snapshots/.gitkeep
│   ├── counters.json                  ← seeded zero-state (per `playbooks/artifact-ids.md`)
│   ├── scorecards.jsonl               ← seeded empty (per `playbooks/project-health.md`)
│   └── health-history.jsonl           ← seeded empty (per `playbooks/project-health.md`)
├── health.md                          ← placeholder until first `aisdlc-synthesize` run
└── templates/                        ← TEAM-OWNED template overrides (see "Template resolution")
    ├── adr.md.tmpl                     ← seeded from lib/templates/adr.md.tmpl; team may edit
    ├── lld.md.tmpl                     ← seeded from lib/templates/lld.md.tmpl
    ├── tech-spec.md.tmpl               ← seeded from lib/templates/tech-spec.md.tmpl
    ├── gaps.md.tmpl                    ← seeded from lib/templates/gaps.md.tmpl
    ├── health.md.tmpl                  ← seeded from lib/templates/health.md.tmpl
    ├── prd.md.tmpl                     ← if `ba` enabled
    ├── pr-faq.md.tmpl                  ← if `pm` enabled
    ├── cross-team-plan.md.tmpl         ← if `tpm` enabled
    ├── arch-spec.md.tmpl               ← if `arch` enabled
    ├── test-plan.md.tmpl               ← if `qa` enabled
    ├── gherkin.feature.tmpl            ← if `qa`/`sdet` enabled (acceptance-criteria format)
    ├── runbook.md.tmpl                 ← if `sre` enabled
    └── pr-review-checklist.md          ← copy of lib/templates/pr-review-checklist.md.tmpl
```

## Template resolution (KB override → kit default)

Every aisdlc skill that renders an artifact (`adr`, `lld`, `qa`/`sdet` test-plans + gherkin, `aisdlc-discover` tech-specs, `aisdlc-synthesize` ddd/ms-boundary/gaps, etc.) resolves its template in this order:

1. `<kb>/templates/<name>.md.tmpl` — **team-managed override**. If present, it wins. Teams edit these in the KB repo to enforce their own LLD/ADR/Gherkin format without forking the kit.
2. `_aisdlc-lib/templates/<name>.md.tmpl` — kit default.

`aisdlc-scaffold-kb` seeds (1) from (2) on first scaffold so the override files exist with placeholders intact. After that the KB copies are the source of truth for that project; the kit defaults are only the fallback when a KB override is absent. **Use the canonical `<name>.md.tmpl` filename** (not `*-template.md`) so resolution is mechanical. A skill MUST log which template path it resolved.

Conditional files driven by `arch.styles` (consult `_aisdlc-lib/arch-styles.md`):

| Style | Adds |
|---|---|
| `ddd_microservices` | `ddd.md`, `ms-boundary.md`, `events.md`, `gaps.md`, `health.md` |
| `modular_monolith` | `ddd.md`, `module-boundary.md`, `gaps.md`, `health.md` |
| `layered_monolith` | `gaps.md`, `health.md` |
| `event_driven` | `ddd.md`, `events.md`, `gaps.md`, `health.md` |
| `frontend_only` | `gaps.md`, `frontend/landscape.md`, `health.md` |
| `library_sdk` | `gaps.md`, `health.md` |
| `data_pipeline` | `pipelines.md`, `gaps.md`, `health.md` |

If multiple styles selected, **union** the file list (each file emitted at most once).

## Pipeline

### Step 1 — Validate
- `agents.config.yaml` exists and is schema-valid.
- `kb_path` is writeable; doesn't already contain a non-empty git repo (else: ask user — fresh init vs add-into-existing).

### Step 2 — Plan
- Compute the full file list (base + per-arch-style + per-service).
- Compute conditional placeholders (greenfield vs brownfield).
- Show the plan. Ask **"Apply?"**.

### Step 3 — Apply
1. `git init` `<kb_path>` if not already a repo.
2. Write `.gitignore` with: `.DS_Store`, `*.swp`, `node_modules`, `__pycache__`, `.venv`, `*.tmp`.
3. Render `README.md` from `kb-readme.md.tmpl`.
4. Seed `<kb>/templates/` with the canonical `<name>.md.tmpl` files (per "Template resolution"): always `adr`, `lld`, `tech-spec`, `gaps`, `health`, `pr-review-checklist`; plus role-gated ones (`prd`/`pr-faq`/`cross-team-plan`/`arch-spec`/`test-plan`/`gherkin.feature`/`runbook`). Copy verbatim from `_aisdlc-lib/templates/` with placeholders intact. Never overwrite an existing KB template (it may be a team edit).
5. Create per-service folders + tech-spec placeholders.
6. Create conditional arch-style files (placeholders for greenfield; left empty for brownfield since `aisdlc-synthesize` fills them).
7. **Initialize `<kb>/.aisdlc/counters.json`** (per `_aisdlc-lib/playbooks/artifact-ids.md`):
   - If file does NOT exist → write zero-state with all known types (`ADR`, `LLD`, `PRD`, `PFAQ`, `XTP`, `ARCH`, `TP`, `AUTO`, `RB`, `SLO`, `SP`, `RETRO`, `DOC`, `UDOC`, `G`, `W`) all set to `0`.
   - If file EXISTS → leave alone (idempotent).
   - In **brownfield** mode (kb already has artifacts), call the **reconciliation algorithm** from `artifact-ids.md` §"Reconciliation": scan every typed dir for max id, seed `counters[T] = max(filesystem_max[T], 0)`.
8. **Initialize health ledgers** (per `_aisdlc-lib/playbooks/project-health.md`): if `<kb>/.aisdlc/scorecards.jsonl` or `<kb>/.aisdlc/health-history.jsonl` don't exist, create them empty. Write `<kb>/health.md` placeholder ("no data yet — run `aisdlc-synthesize`") if absent. Never overwrite existing ledgers.
9. Suggest first commit: `chore(kb): scaffold knowledge base via aisdlc 1.4.0` (do NOT auto-commit).

### Step 4 — Hash + report
- Compute sha256 per file written; record in `<kb>/.aisdlc/scaffold.json`.
- Print summary.

## Greenfield placeholder for `services/<svc>/tech-spec.md`

```
# {{service_name}} — Tech Spec

> Greenfield placeholder. aisdlc 1.0.0.
> Fill in once code lands. Use `_aisdlc-lib/templates/tech-spec.md.tmpl` as the structure.
> When code arrives, run `/aisdlc-discover` to auto-populate.
```

## Hard rules

1. **Idempotent.** Re-running with the same config is a no-op (or only adds new dirs from new services).
2. **Never delete.** If a file exists, leave it alone unless overwriting was confirmed.
3. **Dry-run first.** Show file plan; ask to confirm.
4. **`git init` only if no `.git` present.**
5. **Never auto-commit.** Tell the user the suggested first commit message; let them commit.
6. **No service-specific knowledge.** Tech-specs are placeholders; discovery fills them.

## Failure modes & recovery

| Failure | Detection | Recovery |
|---|---|---|
| `kb_path` is inside `workspace_root` (against project policy) | Step 1 | Warn; ask user to confirm OR move kb_path |
| `kb_path` already has files | Step 1 | List them; ask: merge / abort |
| Disk full | Step 3 | Abort; clean up partial files; report |
| Template missing in BOTH `<kb>/templates/` and `_aisdlc-lib/` | Step 3 / any render | Abort; report which template; suggest re-install or add KB override |
| KB template override has unresolved/invalid placeholders | render time | Report the bad placeholder + path; team owns the override, so do not silently fall back |

## Done-ness

- [ ] All required directories exist.
- [ ] Templates copied into `<kb>/templates/`.
- [ ] Conditional files created per arch styles.
- [ ] `git init` done if new repo.
- [ ] `scaffold.json` snapshot written.
- [ ] **`counters.json` initialized (greenfield) or reconciled (brownfield).**
- [ ] **Health ledgers (`scorecards.jsonl`, `health-history.jsonl`) initialized; `health.md` placeholder written.**
- [ ] First commit suggested (not auto-committed).
- [ ] Plan shown + confirmed before any write.
