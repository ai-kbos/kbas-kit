---
name: kbas-synthesize
description: Roll tech-specs + infra landscape into ddd.md, ms-boundary.md, gaps.md, health.md, conventions.md (and module-boundary / events / pipelines / frontend-landscape per arch styles, plus agent-boundary.md when the agentdev role is active). Stable gap ids across syncs. Conditional emit driven by arch.styles (agent-boundary.md is the one exception — role-driven).
author: Gautam V
version: 1.2.0
---

# Skill: kbas-synthesize

**Persona:** **Gomzy the CTO > Architecture Synthesis**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files. Reflects reality. Stable IDs.

## Purpose

Roll per-service tech-specs + infra landscape into project-wide synthesis docs (`ddd.md`, `ms-boundary.md`, `gaps.md`, `health.md`, `conventions.md`, and arch-style-conditional files) with stable gap ids across syncs.

## Inputs

- `<workspace>/agents.config.yaml`
- All `<kb>/services/<svc>/tech-spec.md`
- `<kb>/infra/landscape.md` (if present)
- Last snapshot at `<kb>/.kbas/snapshots/<latest>/`
- `<kb>/.kbas/snapshots/<latest>/discovery-report.md` (if present — cross-service mismatches found by `kbas-discover`)
- `<kb>/.kbas/scorecards.jsonl`, `<kb>/.kbas/usage-ledger.jsonl`, and `<kb>/.kbas/health-history.jsonl` (if present — per `_kbas-lib/playbooks/project-health.md`)
- `agents.config.yaml.quality.*` (optional weight/threshold overrides, defaulted per `project-health.md`)
- `_kbas-lib/arch-styles.md` (emit matrix)
- `<kb>/templates/engineering-standards.md` (for the Declared cross-check in `conventions.md`)
- `agents.config.yaml.conventions.pattern_learning.*` (optional threshold override, defaulted per `project-conventions.md`)
- Artifact templates (KB-override → kit default): `<kb>/templates/<t>.md.tmpl` if present else `_kbas-lib/templates/<t>.md.tmpl` for `ddd`, `ms-boundary`, `agent-boundary`, `gaps`, `health`, `conventions` (and others per matrix). See **Template resolution** in `kbas-generate`.

## Outputs (driven by `arch.styles` — UNION across selected styles)

| arch.styles ⊇ | Emits |
|---|---|
| `ddd_microservices` | `ddd.md`, `ms-boundary.md`, `events.md`, `gaps.md`, `health.md` |
| `modular_monolith` | `ddd.md`, `module-boundary.md`, `gaps.md`, `health.md` |
| `layered_monolith` | `gaps.md`, `health.md` |
| `event_driven` | `ddd.md`, `events.md`, `gaps.md`, `health.md` |
| `frontend_only` | `frontend/landscape.md`, `gaps.md`, `health.md` |
| `library_sdk` | `gaps.md`, `health.md` |
| `data_pipeline` | `pipelines.md`, `gaps.md`, `health.md` |

Always emits: `gaps.md`, `health.md`, `conventions.md`, `<kb>/.kbas/decisions-index.json`. Always updates: `agents.config.yaml.anti_patterns[]`.

**Role-driven exception:** `agent-boundary.md` is emitted whenever `agentdev` ∈ resolved `skills.roles`, **independent of `arch.styles`** — union it in on top of whatever the table above produces. See `_kbas-lib/arch-styles.md` §"Role-driven artifact".

## Pipeline

### Step 1 — Read all sources
- Every `tech-spec.md` (parse §13 anti-patterns, §15 gaps, §14 compliance, §12 conventions).
- `infra/landscape.md` (parse §14 anti-patterns, §15 open questions).
- **`discovery-report.md`** from the latest snapshot, if present. Each cross-service mismatch it records (consumes-vs-publishes drift, cross-DB read not mirrored, two specs disagreeing on a shared fact) is a **first-class gap candidate** — ingest it, don't rediscover it. Tag these `category: Architecture` and cite both services in the gap's `where`. If a mismatch is already represented by an existing gap, reuse that id.
- Previous `gaps.md` if present (for stable id mapping).

### Step 2 — Compute the emit set
- Per `_kbas-lib/arch-styles.md` × `agents.config.yaml.arch.styles`.
- Union output files.
- Union in `agent-boundary.md` if `agentdev` ∈ resolved `skills.roles` (role-driven, not arch-style-driven).

### Step 3 — Render `gaps.md` (always)

Aggregation rules:
1. Each anti-pattern row from every tech-spec / landscape **and each mismatch in `discovery-report.md`** becomes a candidate gap.
2. Group by category: **Architecture / Service-level / Frontend / Data / Infra-DevOps / Security / Compliance / Agentic-AI**. `Agentic-AI` rows come from tech-spec §19 (only populated when `agentdev` ∈ `skills.roles`) plus severity guidance in `_kbas-lib/playbooks/pitfalls/agentic-ai.md`.
3. Compute stable id:
   - If a gap with the same `(category, normalized_title, normalized_where)` existed in the previous `gaps.md`, **reuse its id**.
   - Otherwise, assign the next free id from the global counter `G` in `<kb>/.kbas/counters.json` (`next = counters.G + 1`); increment and write `counters.json` before writing `gaps.md`. There is no separate `gap-counter.json`.
4. For gaps **no longer observed** in the new tech-specs:
   - Move to "Closed gaps" section with `closed_at` = synthesis run timestamp.
   - If a closing ADR is detected (gap status was `ADR-NNNN-LINKED` AND that ADR is `Implemented`), record the ADR.
   - If status was `OPEN` (auto-fixed without ADR), still close it with `closed_at` and note "auto-fixed (no ADR)".
5. Compute the **Recommended ordering**:
   - All `S1`s, ordered by blast radius (count of services in `where` field).
   - Then `S2`s with cross-context impact.
   - Then `S2`s local to one service.
   - Then `S3`s.
   - Within tier, prefer gaps that "close more" (heuristic: the gap row that, if fixed, would close the most other rows by reading the "Detail" column).

### Step 3.5 — Compute & render `health.md` (always, per `_kbas-lib/playbooks/project-health.md`)

1. Read `<kb>/.kbas/scorecards.jsonl` and `<kb>/.kbas/usage-ledger.jsonl` (create empty if absent) and the latest snapshot `manifest.json` for per-service `lines`.
2. Compute **Risk Index** per service and project-wide from the just-rendered `gaps.md` rows + `agents.config.yaml.waivers[]` (severity-weighted, size-normalized — see playbook §"Risk Index").
3. Compute **Quality Index** from `scorecards.jsonl` entries in the current window (since the last snapshot; all-time on first run). `N/A` if zero entries.
4. Compute **Efficiency Index** from `usage-ledger.jsonl` in the same window (deflection rate, T1 share, tokens/artifact — see playbook §"Efficiency Index"). `N/A` if zero entries. **Does not fold into Health Grade.**
5. Compute **Health Grade** (`A`–`F`) from Risk + Quality only (pre-2.2.0 formula — Efficiency is reported alongside).
6. **Task Rollup / Role ROI (deterministic, required):** run the kit reference tool — do not hand-sum in prose:
   ```bash
   node <_kbas-kit>/scripts/health-rollups.mjs \
     --usage <kb>/.kbas/usage-ledger.jsonl \
     --agents <workspace>/agents.config.yaml \
     --json
   ```
   Merge stdout JSON into the `health.md` template context: `task_rollups`, `role_roi`, `has_task_rollup`, `has_role_roi`, `total_cost_display`, `total_time_saved_display`. If the ledger has **zero** rows with non-null `session_id`, set `has_task_rollup: false` and omit the Task Rollup section (playbook §Task Rollup step 7); `has_role_roi` still follows tool output for per-role rows. On malformed ledger lines, follow playbook skip+`WARN` — the tool already skips bad JSONL lines.
7. Append one line to `<kb>/.kbas/health-history.jsonl` with `{ts, risk_index, quality_index, efficiency_index, health, grade, snapshot, deflection_rate, tokens_per_artifact}` (`efficiency_index` / `deflection_rate` / `tokens_per_artifact` may be `null` when N/A).
8. Render `health.md` from the resolved template (KB-override → kit default), including per-service breakdown, top risk contributors, quality dimension breakdown, **efficiency breakdown**, Task Rollup + Role ROI when `has_task_rollup`, and trend (last 2 `health-history.jsonl` rows, if present).
9. If `agents.config.yaml.quality.block_below_grade` is set and the new grade is at/below it, surface a `WARN` in the Step 11 summary (still writes the file — gating is a project CI decision, not this skill's).

### Step 3.6 — Render `conventions.md` (always)

Execute **`_kbas-lib/playbooks/project-conventions.md`** (normalize/dedupe §12, status, declared cross-check, doc_patterns, stable sort). `drift` empty on first render — `kbas-refresh-kb` fills it. Skip entire step when `conventions.pattern_learning.enabled: false`.

### Step 4 — Render `ddd.md` (when applicable)
- Strategic subdomains: derived from project domain + service ownership; **ASK** if not inferable.
- Bounded contexts: one per service (or per module for modular monolith).
- Ubiquitous language: aggregate from tech-specs §3 (API surface) + §5 (data) + §3.4 (auth conventions); promote terms used across ≥ 2 contexts.
- Forbidden synonyms: detect aliases (e.g., `customer` vs `account` vs `client`); flag the dominant one as canonical.
- Context map: auto-drawn from publishes/consumes/calls in tech-specs §3, §4.
- Aggregate consistency: derive from §5 (data — which tables form a consistency boundary).
- Forbidden patterns: derived from S1 gaps in `gaps.md` filtered by arch-level scope.

### Step 5 — Render `ms-boundary.md` (when applicable)
- One row per service.
- Owns / Publishes / Consumes / Calls / Data store / API surface / Drift filled from tech-spec.
- Cross-context rules: project policy from `agents.config.yaml.arch.principles` + `data.cross_db_policy` + standard rules.
- Tenancy model: from `agents.config.yaml` (if set) + tech-spec evidence.
- Blast-radius matrix: derived from publishes/consumes graph (BFS).

### Step 5.5 — Render `agent-boundary.md` (when `agentdev` ∈ resolved `skills.roles`)
- One entry per agent/flow observed in each service's tech-spec §19 (Agentic-AI surface).
- Model routing table: aggregate every model id + calling agent + gateway across services; budgets from LLDs where stated, else `LLD must specify`.
- RAG index ownership: aggregate from tech-spec §19's vector-store/index observations.
- Cross-agent rules: project policy from `agents.config.yaml.stack.agentic_ai` + standard rules.
- Tenancy model: fill only if `stack.agentic_ai.multi_tenant_rag` is true; else `N/A — single tenant`.
- Forbidden patterns: derived from S1/S2 `Agentic-AI` gaps.
- Eval / golden-set posture: from `stack.agentic_ai.eval_harness` + latest eval run evidence in tech-specs.
- Blast-radius matrix: derived from the model-routing + agent-context map (which flows share a model or a RAG index).

### Step 6 — Render conditional files (`events.md` / `module-boundary.md` / `pipelines.md` / `frontend/landscape.md`)
Same pattern: aggregate, render, version.

### Step 7 — Update `agents.config.yaml.anti_patterns[]`
Populate with `{id, severity, title, where, category}` for every OPEN gap. Role skills consume this at emit time.

### Step 7.5 — Emit `<kb>/.kbas/decisions-index.json` (always)

Deterministic keyword/category index for ADR/arch recall — **no embeddings, no external API**. Built only from already-structured sources:

1. Every row in the just-rendered `gaps.md` → `{ id, type: "G", title, tags: [category], service: where-service-if-parseable, status }`.
2. Every ADR under `<kb>/adr/ADR-*.md` — read frontmatter → `{ id, type: "ADR", title, tags: linked.gaps + status, service: linked.service, status }`.
3. Every LLD under `<kb>/services/*/lld/LLD-*.md` — read frontmatter → `{ id, type: "LLD", title, tags: linked.adr + linked.jira, service: linked.service, status }`.
4. Every ARCH under `<kb>/arch/ARCH-*.md` — same shape with `type: "ARCH"`.

Write:

```json
{
  "kbas_version": "<pin>",
  "updated_at": "<iso8601>",
  "entries": [ { "id", "type", "title", "tags", "service", "status", "path" }, ... ]
}
```

Sort `entries` by `(type, id)` for byte-stable output. Skip files missing frontmatter `id` (log `WARN`, continue). `arch` / `adr` roles grep this index by tag/category overlap before drafting — same spirit as `artifact-ids.md` duplicate-intent, generalized beyond exact driver match.

### Step 8 — Diff vs current files (DRY-RUN)

For each output file:
- If file exists and is byte-identical → skip.
- If file exists and differs → show unified diff; ask **Apply / Skip / Save-as `.next`**.
- If file does not exist → show preview; ask **Create**.

### Step 9 — Atomic write

Either every approved write succeeds, or none. Use `<kb>/.kbas/staging/` then move into place.

### Step 10 — Update snapshot
- Hash every emitted file; record into the active snapshot manifest.
- Update `agents.config.yaml.discovery.snapshot_path`.

### Step 11 — Summary

```
kbas-synthesize complete.
Emitted: <list of files>
Gaps: NEW=<a>, UNCHANGED=<b>, CLOSED=<c>
ADR backlog: S1=<x>, S2=<y>, S3=<z>
Health: grade=<G> (risk=<r>, quality=<q or N/A>) [WARN: at/below block_below_grade]
Conventions: established=<a>, candidates=<b>, declared=<c> (see conventions.md)
Decisions index: <kb>/.kbas/decisions-index.json (entries=<n>)
Top 3 next ADRs:
  1. <title>  (closes <id>, <id>)
  2. ...
```

## Hard rules

1. **Driven by `arch.styles`.** Don't emit `ddd.md` for `library_sdk`-only projects. Exception: `agent-boundary.md` is driven by role membership (`agentdev` ∈ `skills.roles`), not `arch.styles`.
2. **Stable gap ids.** Never renumber across syncs.
3. **Append CLOSED, don't delete.** Closed gaps stay in the file.
4. **Reflect reality.** Synthesis is aggregation, not invention.
5. **Atomic.** All-or-nothing write.
6. **Diff-and-confirm.** No silent overwrites.
7. **Health is a heuristic.** Never gate the write on it; `block_below_grade` only affects the WARN in the summary (project CI decides what to do with that).
8. **Ledgers are append-only.** `scorecards.jsonl` / `usage-ledger.jsonl` / `health-history.jsonl` are never rewritten, only appended.

## Failure modes

| Failure | Detection | Recovery |
|---|---|---|
| Tech-spec missing for a service in `repos.list` | Step 1 | Abort; ask user to run `kbas-discover` for missing service |
| `counters.json` missing/corrupted or no `G` key | Step 3 | Rebuild `counters.G` from max id in existing `gaps.md`; warn user |
| `scorecards.jsonl` missing or empty | Step 3.5 | Quality Index = `N/A`; Health Grade falls back to risk-only |
| `usage-ledger.jsonl` missing or empty | Step 3.5 | Efficiency Index = `N/A`; Health Grade unaffected |
| Malformed line in `scorecards.jsonl` / `usage-ledger.jsonl` / `health-history.jsonl` | Step 3.5 | Skip line, log `WARN: malformed ledger line`, continue |
| `<kb>/templates/engineering-standards.md` missing | Step 3.6 | Render `conventions.md` without `declared_crosscheck` (empty table + note "run kbas-generate to seed engineering-standards.md"); do not abort |
| Two tech-specs disagree on a fact (e.g., who owns table X) | Step 4-5 | Surface as an Open Question in `ddd.md` / `ms-boundary.md`; do NOT auto-resolve |
| User rejects all diffs at Step 8 | — | No-op; cleanup staging |
| Atomic write fails partway | Step 9 | Roll back staging; report state |

## Idempotency

Same inputs → byte-identical outputs, **except** `health-history.jsonl`, which always appends a new timestamped row (the fact that a run happened) even if `risk_index`/`quality_index`/`grade` are unchanged. Stable gap ids guarantee `gaps.md` (and everything derived from it) is byte-identical even when the order of tech-spec aggregation varies.

## Done-ness

- [ ] All required files (per arch-style matrix) emitted.
- [ ] Gap ids stable.
- [ ] CLOSED gaps audit-trailed.
- [ ] `agents.config.yaml.anti_patterns[]` populated.
- [ ] **`health.md` computed + rendered; `health-history.jsonl` appended.**
- [ ] **`conventions.md` computed + rendered (Established/Candidate/Declared; stable sort).**
- [ ] **`decisions-index.json` emitted (deterministic; sorted entries).**
- [ ] Diff shown + confirmed before each write.
- [ ] Snapshot updated.
- [ ] Summary printed.
