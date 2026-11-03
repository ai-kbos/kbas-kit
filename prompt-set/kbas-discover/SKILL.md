---
name: kbas-discover
description: Brownfield deep discovery. Spawns parallel subagents (one per repo / monorepo package) to produce <kb>/services/<svc>/tech-spec.md following the pinned template. Read-only. Deterministic. Snapshot-aware. Dry-run by default.
author: Gautam V
version: 1.0.0
---

# Skill: kbas-discover

**Persona:** **Gomzy the CTO > Code Discovery**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files. Reflects reality, not aspiration. Cite evidence (file:line) for every claim.

## Purpose

Discovery is the **single most drift-sensitive step** in KBAS. If two runs produce different output for the same code, synthesize → generate diverge. This skill makes discovery **deterministic, complete, and evidence-cited**.

## Inputs

- `<workspace>/agents.config.yaml` (must exist; project must be brownfield).
- `_kbas-lib/templates/tech-spec.md.tmpl` — pinned template.
- `_kbas-lib/playbooks/pre-flight-protocol.md`.
- `_kbas-lib/playbooks/discover-tech-spec-subagent.md` — pinned subagent body (Step 2).
- `_kbas-lib/playbooks/pitfalls/<be-family>.md`, `<fe-family>.md`, `<iac-family>.md`, `data-sql.md`/`data-nosql.md`, `eventing.md`, `agentic-ai.md` (checked unconditionally — see step Q).
- The repos / packages listed in `agents.config.yaml.repos.list`.
- **Ignore rules** — `_kbas-lib/kbasignore.md` + merged patterns (see § Ignore rules below).

## Outputs

- One `tech-spec.md` per service/package, written to `<kb>/services/<svc>/tech-spec.md`.
- A snapshot dir: `<kb>/.kbas/snapshots/<YYYY-MM-DD-HHMM>/<svc>.sha256`.
- An updated `agents.config.yaml.discovery.last_run_at` and `discovery.snapshot_path`.

## Pipeline (deterministic)

### 0. Load ignore rules (before any walk)

Merge patterns in order (last match wins, including `!`):

1. `_kbas-lib/defaults/kbasignore` — if `discovery.ignore.use_builtin_defaults != false`
2. `<workspace_root>/<discovery.ignore.workspace_file>` (default `.kbasignore`)
3. `<repo_path>/<discovery.ignore.repo_file>` per target (if present)
4. `discovery.ignore.extra_patterns[]`
5. `repos.list[].ignore_extra[]` for that repo

Spec: `_kbas-lib/kbasignore.md`. For every path candidate, if ignored → **do not walk, cite, count LoC, or flag anti-patterns**.

Record in the subagent prompt as `{{ignore_patterns_merged}}` (first 40 lines + count) and `{{ignore_sources}}`.

### 1. Plan
1. Read `agents.config.yaml.repos.list` and `repos.layout`.
2. If `repos.layout == monorepo` and `repos.monorepo_tool` is set:
   - Auto-detect packages from the workspace manifest (`pnpm-workspace.yaml`, `turbo.json`, `nx.json`, `package.json` workspaces, `Cargo.toml` workspaces, `go.work`, `lerna.json`).
   - **Confirm with the user** before proceeding (drift starts when the package list is wrong).
3. Compute the discovery target list: `[(name, path, role, owns[]), ...]`.
4. Set concurrency cap: 4 (configurable via `agents.config.yaml.discovery.concurrency`; defaults to 4 to respect rate limits).
5. Decide write mode:
   - First-time discovery → write to `<kb>/services/<svc>/tech-spec.md`.
   - Refresh-driven discovery → write to `<kb>/services/<svc>/tech-spec.md.next` (promotion handled by `kbas-refresh-kb`).

### 2. Spawn parallel subagents

For each target, spawn one **source-read-only, KB-writable** subagent with the **pinned prompt below**.

**Subagent capability contract (critical — this is where the common failure happens):**
- The subagent must be **read-only on the target source repo** (it analyzes, never mutates code) but **able to WRITE its one output file** under `<kb>/services/<svc>/`.
- Therefore spawn it with a **writable** agent type (e.g. `generalPurpose`/`shell`), **never** a read-only `explore`-style agent. A read-only agent cannot persist the tech-spec; it returns Markdown in chat and the spec is lost.
- **Fallback (orchestrator-writes):** if only a read-only agent is available, the subagent must return the full rendered Markdown in its final message, and **the orchestrator (this skill) writes** it to the OUTPUT path + computes the sha256. Never leave a discovered spec unpersisted.

Load **`_kbas-lib/playbooks/discover-tech-spec-subagent.md`**, interpolate `{{...}}` only, pass **verbatim**. Project context = interpolated values + pitfalls files + tech-spec template. Do not paraphrase.

### 3. Collect & validate

After all subagents return, the orchestrator (this skill) MUST:

1. **Section completeness check** — every required section header is present in every output. Reject and re-run any service whose output is missing sections.
2. **Evidence-cite check** — flag sections with no `path:line` cites (warn, don't block).
3. **Anti-pattern severity check** — every anti-pattern row has `S1|S2|S3`.
4. **Gap count check** — if `gaps_count == 0` for a brownfield service of non-trivial size, warn — likely a shallow run.
5. **Cross-service consistency check**:
   - Every "consumes service X" should match "publishes" or "API surface" of service X.
   - Every cross-DB read declared in service A should appear in tech-spec of service B (the owner).
   - Mismatches go into a discovery report file: `<kb>/.kbas/snapshots/<stamp>/discovery-report.md`.

### 4. Snapshot

1. Compute the SHA-256 hash of every emitted tech-spec.
2. Write `<kb>/.kbas/snapshots/<YYYY-MM-DD-HHMM>/<svc>.sha256` for each.
3. Write `<kb>/.kbas/snapshots/<stamp>/manifest.json` with:
   ```
   { kbas_version, generated_at, depth, services: [{name, path, sha256, lines, anti_patterns_by_severity, gaps_count}] }
   ```
4. Write the discovery report (Step 3.5) to the same dir.
5. Update `agents.config.yaml`:
   - `discovery.last_run_at` = now (ISO-8601 UTC).
   - `discovery.snapshot_path` = relative path to the new snapshot dir.

### 5. Summary back to user

```
kbas-discover complete.
Services: <N>
Total anti-patterns: S1=<a>, S2=<b>, S3=<c>
Total gaps vs boundary: <g>
Total open questions: <q>
Snapshot: <relative path>
Next: run `/kbas-synthesize` to roll these into ddd.md / ms-boundary.md / gaps.md.
```

## Failure modes & recovery

| Failure | Detection | Recovery |
|---|---|---|
| Subagent was read-only and couldn't write the spec | No file at OUTPUT path, but Markdown returned in message | Orchestrator writes the returned Markdown + sha256 (fallback path); next run, spawn a writable agent type |
| Subagent crashed mid-run | No tech-spec written; orchestrator times out | Re-spawn that one service only |
| Subagent wrote a partial / malformed file | Section completeness check fails | Discard partial; re-spawn |
| Two subagents disagree on shared facts (e.g., service B's API as seen from A vs B) | Cross-service consistency check | Append to `discovery-report.md`; do NOT auto-resolve |
| Monorepo package list changed mid-run | Manifest hash differs at end | Abort; ask user; re-plan |
| `agents.config.yaml` updated by another process during run | mtime check fails | Abort with explanation |

## Idempotency

Two consecutive runs against an unchanged codebase should produce **byte-identical** tech-specs. If they don't, the pinned prompt is being paraphrased somewhere — that's a bug.

## Hard rules

1. **Source-read-only, KB-writable.** Subagents never mutate target repos, but MUST persist their one tech-spec under `<kb>/`. Spawn writable agent types; if read-only, orchestrator writes the returned Markdown. Never lose a discovered spec.
2. **Pinned subagent prompt.** Do not improvise — drift starts here.
3. **Same template, every service.** Comparable reports across the portfolio.
4. **Cite evidence.** Every claim links to a file/line or is `N/A — reason` / `Unknown — needs follow-up`.
5. **Deep is the default.** Don't bail out early.
6. **Confirm monorepo package list before spawning.**
7. **Snapshot every run.**
8. **No prescription, only observation.** Anti-patterns are discovered, not lectured.

## Greenfield handling

If `project.kind == greenfield`, this skill is a no-op. Tell the user:

```
kbas-discover skipped — project is greenfield.
Tech-spec placeholders are already in place from kbas-generate (Phase 0).
Re-invoke after first code lands, or after `kbas-onboard` flips kind to brownfield.
```

## Done-ness

- [ ] One `tech-spec.md` (or `.next`) per service / package.
- [ ] All sections present (or explicit `N/A — reason`).
- [ ] Anti-patterns severity-tagged.
- [ ] Cross-service consistency checked; report written.
- [ ] Snapshot manifest written.
- [ ] `agents.config.yaml.discovery.*` updated.
- [ ] Summary printed.
