---
name: aisdlc-scaffold-kb
description: Creates the <project>-kb/ tree (README, dirs, templates, conditional arch-style files) based on agents.config.yaml. Idempotent; safe to re-run. Dry-run by default.
author: Gautam V
version: 1.1.0
---

# Skill: aisdlc-scaffold-kb

**Persona:** **Gomzy the CTO > KB Scaffolding**
Asks first. No fluff. Idempotent.

## Inputs

- `<workspace>/agents.config.yaml` (must exist).
- `_aisdlc-lib/templates/kb-readme.md.tmpl`
- `_aisdlc-lib/templates/{adr,lld,pr-review-checklist}.md.tmpl`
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
│   └── counters.json                  ← seeded zero-state (per `playbooks/artifact-ids.md`)
└── templates/
    ├── adr-template.md                ← copy of lib/templates/adr.md.tmpl with placeholders intact
    ├── lld-template.md                ← copy of lib/templates/lld.md.tmpl
    ├── prd-template.md                ← copy of lib/templates/prd.md.tmpl (if `ba` enabled)
    ├── pr-faq-template.md             ← copy of lib/templates/pr-faq.md.tmpl (if `pm` enabled)
    ├── cross-team-plan-template.md    ← copy of lib/templates/cross-team-plan.md.tmpl (if `tpm` enabled)
    ├── arch-spec-template.md          ← copy of lib/templates/arch-spec.md.tmpl (if `arch` enabled)
    ├── test-plan-template.md          ← copy of lib/templates/test-plan.md.tmpl (if `qa` enabled)
    ├── runbook-template.md            ← copy of lib/templates/runbook.md.tmpl (if `sre` enabled)
    └── pr-review-checklist.md         ← copy of lib/templates/pr-review-checklist.md.tmpl
```

Conditional files driven by `arch.styles` (consult `_aisdlc-lib/arch-styles.md`):

| Style | Adds |
|---|---|
| `ddd_microservices` | `ddd.md`, `ms-boundary.md`, `events.md`, `gaps.md` |
| `modular_monolith` | `ddd.md`, `module-boundary.md`, `gaps.md` |
| `layered_monolith` | `gaps.md` |
| `event_driven` | `ddd.md`, `events.md`, `gaps.md` |
| `frontend_only` | `gaps.md`, `frontend/landscape.md` |
| `library_sdk` | `gaps.md` |
| `data_pipeline` | `pipelines.md`, `gaps.md` |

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
4. Copy templates (adr / lld / pr-review-checklist) to `<kb>/templates/`.
5. Create per-service folders + tech-spec placeholders.
6. Create conditional arch-style files (placeholders for greenfield; left empty for brownfield since `aisdlc-synthesize` fills them).
7. **Initialize `<kb>/.aisdlc/counters.json`** (per `_aisdlc-lib/playbooks/artifact-ids.md`):
   - If file does NOT exist → write zero-state with all known types (`ADR`, `LLD`, `PRD`, `PFAQ`, `XTP`, `ARCH`, `TP`, `AUTO`, `RB`, `SLO`, `SP`, `RETRO`, `DOC`, `UDOC`, `G`, `W`) all set to `0`.
   - If file EXISTS → leave alone (idempotent).
   - In **brownfield** mode (kb already has artifacts), call the **reconciliation algorithm** from `artifact-ids.md` §"Reconciliation": scan every typed dir for max id, seed `counters[T] = max(filesystem_max[T], 0)`.
8. Suggest first commit: `chore(kb): scaffold knowledge base via aisdlc 1.1.0` (do NOT auto-commit).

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
| Template missing in `_aisdlc-lib/` | Step 3 | Abort; report which template; suggest re-install |

## Done-ness

- [ ] All required directories exist.
- [ ] Templates copied into `<kb>/templates/`.
- [ ] Conditional files created per arch styles.
- [ ] `git init` done if new repo.
- [ ] `scaffold.json` snapshot written.
- [ ] **`counters.json` initialized (greenfield) or reconciled (brownfield).**
- [ ] First commit suggested (not auto-committed).
- [ ] Plan shown + confirmed before any write.
