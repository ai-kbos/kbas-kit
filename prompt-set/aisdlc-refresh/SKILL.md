---
name: aisdlc-refresh
description: Re-runs discovery and synthesis on an already-onboarded project. Snapshot-diff aware. Auto-closes gaps that are no longer observed. Surfaces project health (risk/quality) deltas. Re-emits skills only if agents.config.yaml or KB content changed. Dry-run by default.
author: Gautam V
version: 1.2.0
---

# Skill: aisdlc-refresh

**Persona:** **Gomzy the CTO > Drift Refresh**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files. Idempotent. Surfaces deltas; doesn't bulldoze.

## Inputs

- `<workspace>/agents.config.yaml` (must exist).
- Latest snapshot at `<kb>/.aisdlc/snapshots/<latest>/` (may be absent → Step 0 cold-start).
- All `tech-spec.md`, `infra/landscape.md`, `gaps.md` from previous run.
- `<workspace>/.aisdlc/last-emit.json` (last emit snapshot).

## Outputs (written to `.next` first)

- New tech-spec per service: `<kb>/services/<svc>/tech-spec.md.next`.
- New infra landscape: `<kb>/infra/landscape.md.next`.
- New ddd / ms-boundary / gaps / events / pipelines / health: `<kb>/<file>.md.next`.
- Diff report: `<kb>/.aisdlc/snapshots/<new>/refresh-report.md`.
- Appended row: `<kb>/.aisdlc/health-history.jsonl` (per `_aisdlc-lib/playbooks/project-health.md`).
- Re-emitted Claude / Cursor / Copilot files (if needed) per `aisdlc-emit`.

## Pipeline

### Step 0 — Baseline / cold-start bootstrap

Refresh is snapshot-diff driven, so it needs a baseline. Establish one before diffing:

1. **No snapshot dir at all** (`<kb>/.aisdlc/snapshots/` empty or missing) → **cold start**. There is nothing to diff against. Do NOT silently re-discover everything as "changed" without telling the user. Report: "No baseline snapshot — this is a first refresh." Then treat every repo as new (Step 2 discovers all), and after synthesis, write the first manifest as the baseline.
2. **Snapshot exists but predates the manifest schema** (no `manifest.json`, or `manifest.schema_version` missing/older) → rebuild a baseline manifest from the current `tech-spec.md` files (hash each; mark `bootstrapped: true`), then proceed.
3. **`repos.list` changed since the baseline** (see Step 1) → handle added/removed repos explicitly, not as generic "changed".

Manifest schema (written by `aisdlc-discover` Step 4 and by this step):
```
{
  "schema_version": 2,
  "aisdlc_version": "<x.y.z>",
  "generated_at": "<iso8601>",
  "depth": "quick|medium|deep",
  "bootstrapped": false,
  "repos_hash": "<sha256 of sorted repos.list names+paths>",
  "services": [ { "name", "path", "sha256", "lines", "anti_patterns_by_severity", "gaps_count" } ]
}
```

### Step 1 — Diff inventory

First, **diff the repo set** itself:
- `added` = repos in `agents.config.yaml.repos.list` with no entry in the baseline manifest `services[]`.
- `removed` = entries in the baseline manifest with no matching repo in `repos.list`.
- `present` = the intersection.
- If `repos_hash` differs from baseline, the set changed — log added/removed in the refresh report.

Then, for every repo in `present`:
1. Compute the source-tree hash now (manifest of relevant files: source dirs, manifest files, IaC) **excluding paths matched by merged `.aisdlcignore` rules** (same merge as `aisdlc-discover` §0).
2. Compare to the hash recorded in the baseline manifest.
3. Result: list of repos that changed and repos that did not.

`added` repos are always treated as changed (full discovery). For `removed` repos, ASK the user: archive their `tech-spec.md` to `<kb>/.aisdlc/archive/` and close their gaps, or keep as-is.

### Step 2 — Re-discover changed repos

- For each changed repo, invoke `aisdlc-discover` for **that one service** with `write_mode = "next"`.
- Skip unchanged repos.
- Same for infra: re-run `aisdlc-discover-infra` only if any IaC root changed.

### Step 3 — Re-synthesize

Invoke `aisdlc-synthesize` with `read_mode = "next-or-current"`:
- For changed services, read `tech-spec.md.next`.
- For unchanged services, read `tech-spec.md`.
- Output goes to `<kb>/<file>.md.next`.

### Step 4 — Compute deltas

For each output file (`gaps.md`, `ddd.md`, `ms-boundary.md`, etc.):
- Diff `<file>.md` (current) vs `<file>.md.next` (new).
- Categorize:
  - **NEW gaps** (anti-patterns observed now that weren't before).
  - **CLOSED gaps** (anti-patterns that were observed before and are now gone).
  - **MOVED gaps** (severity changed; service moved; etc.).

For closed gaps:
- If the gap status was `ADR-NNNN-LINKED` and that ADR is now `Implemented`, mark **closed-by-ADR-NNNN**.
- If the gap status was `OPEN` (no ADR), mark **auto-fixed (no ADR)** and surface this as suspicious — fixes without ADRs may indicate undocumented decisions.

**Health delta** (per `_aisdlc-lib/playbooks/project-health.md`): `health.md.next` is already computed by the Step 3 `aisdlc-synthesize` call (its own Step 3.5), which also appends the new row to `health-history.jsonl`. Read the last two rows of that ledger and compute `Δrisk`, `Δquality`, `Δhealth`, and grade transition (e.g. `C → B`). If `agents.config.yaml.quality.block_below_grade` is set and crossed downward this run, flag it prominently (not silently) in the refresh report — still does not block Step 6 by itself.

### Step 5 — Generate refresh report

`<kb>/.aisdlc/snapshots/<new>/refresh-report.md`:

```markdown
# aisdlc refresh report — {{date}}

## Repos changed
- <repo-a>: <N files changed> (<M LoC delta>)
- <repo-b>: unchanged

## Tech-spec deltas
- <repo-a>: +X anti-patterns, −Y anti-patterns, ±Z

## Aggregate gap deltas
- NEW (S1=<a>, S2=<b>, S3=<c>)
- CLOSED-by-ADR (<list>)
- AUTO-FIXED-without-ADR (<list — surface for review>)

## Project health
- Grade: <old_grade> → <new_grade>  (Δhealth=<±n>)
- Risk Index: <old> → <new>  (Δ=<±n>)
- Quality Index: <old or N/A> → <new or N/A>  (Δ=<±n or n/a>)
- [WARN: crossed block_below_grade=<X>] ← only if configured and breached this run

## ADR / LLD status changes detected
- ADR-0017: Proposed → Implemented (per closed gap evidence)
- LLD ABC-123: still in Draft after 14d (stale)

## Emit recompute
- agents.config.yaml.sha256 unchanged: false
- KB content sha256 unchanged: false
- → re-emit triggered for: <list>
```

### Step 6 — Apply (with confirm)

For each `.next` file:
- Show diff vs current.
- Ask: **Apply / Skip / Save as `.next` for later**.

Apply replaces current file with `.next`; the `.next` file is removed afterwards.

### Step 6.5 — Reconcile artifact counters

Per `_aisdlc-lib/playbooks/artifact-ids.md` §"Reconciliation":

0. **Migrate legacy `gap-counter.json` if present:** read its value into `counters.G` (take the max of the two if both exist), then delete `gap-counter.json`. `counters.json` is now the single source for `G` too.
1. Read `<kb>/.aisdlc/counters.json`.
2. For each typed artifact dir (`adr/`, `services/<svc>/lld/`, `prd/`, `pm/`, `tpm/`, `arch/`, `qa/`, `runbooks/`, `scrum/`, `docs/dev/`, `docs/user/`):
   - Walk files matching `<TYPE>-NNNN-*.md`.
   - Compute `filesystem_max[T]`.
   - If `counters[T] < filesystem_max[T]` → bump and log `WARN: counter drift on <T>: <old> → <new>`.
3. Detect **versioning anomalies** (and add to refresh report §"Versioning anomalies"):
   - Files with `supersedes: X` where `X` is not `Status: Superseded`.
   - Files with `Status: Superseded` whose `superseded_by` points to a non-existent id.
   - Two non-superseded artifacts pointing at the same Jira / OKR / driver id (silent duplicates → `DUPLICATE_INTENT` warning).
4. Write back `counters.json` with bumped values + new `updated_at`.

### Step 7 — Re-emit (if needed)

If `agents.config.yaml.sha256` or any KB anti-pattern row changed → invoke `aisdlc-emit`. Otherwise skip.

### Step 8 — Snapshot

- Move the new snapshot to `<kb>/.aisdlc/snapshots/<YYYY-MM-DD-HHMM>/`.
- Update `agents.config.yaml.discovery.last_run_at` and `discovery.snapshot_path`.
- Update `<workspace>/.aisdlc/last-emit.json` if re-emit ran.

### Step 9 — Summary

```
aisdlc-refresh complete.
Repos changed: <N>
Tech-specs updated: <K>
Gaps NEW: <a>; CLOSED-by-ADR: <b>; AUTO-FIXED: <c>
Health: <old_grade> → <new_grade> (risk Δ<±r>, quality Δ<±q or n/a>)
Re-emit: <yes/no>
Refresh report: <path>
```

## Idempotency proof

If nothing changed since last snapshot:
- Step 1 reports zero changed repos.
- Step 2 skips.
- Step 3 produces byte-identical output.
- Step 4 reports zero deltas.
- Step 6 applies nothing.
- Step 7 skips re-emit.
- Step 8 still writes a fresh snapshot manifest, but its `services` array is identical except for `generated_at`.
- `health-history.jsonl` still gains a row (timestamped fact of the run), but `risk_index`/`quality_index`/`grade` are unchanged from the prior row.

This is the **happy path**. Run `aisdlc-refresh` regularly; it should usually be a near-no-op.

## Hard rules

1. **`.next` first.** Never overwrite live KB files until user confirms.
2. **Diff visible.** Every applied change showed its diff.
3. **Stable gap ids.** Maintained by synthesize.
4. **Don't re-discover unchanged repos.** Cheap + deterministic.
5. **Surface "auto-fixed without ADR".** A closed gap that didn't go through an ADR is a documentation debt.
6. **Re-emit only when needed.** No-op refreshes don't churn workspace files.
7. **Health delta always shown, never gates by itself.** `block_below_grade` breach is a flagged WARN, not an auto-abort.
8. **`health-history.jsonl` is append-only.** Never rewritten, even on `.next` rollback.

## Failure modes

| Failure | Detection | Recovery |
|---|---|---|
| No baseline snapshot at all | Step 0 | Cold start: announce it, discover all, write first manifest as baseline |
| Snapshot present but no/old `manifest.json` | Step 0 | Rebuild baseline manifest from current tech-specs (`bootstrapped: true`) |
| `repos.list` changed (added/removed repos) | Step 1 | Added → full discover; removed → ASK archive-or-keep |
| Legacy `gap-counter.json` found | Step 6.5 | Migrate value into `counters.G`; delete stale file |
| User rejects all diffs | Step 6 | Cleanup `.next` files; no live changes |
| Discovery subagent crashes mid-run | Step 2 | Re-spawn that one repo |
| Re-emit fails | Step 7 | Live KB already updated; emit will fail open (skip + report); user fixes + reruns `aisdlc-emit` |
| `health-history.jsonl` has < 2 rows | Step 4 | Report "no trend yet" instead of a Δ; not an error |
| `quality.block_below_grade` breached | Step 4 | Flag prominently in refresh report + summary; do NOT auto-abort Step 6 |

## When to run

- Before opening a new ADR or LLD (refresh first → ground-truth lighthouse files).
- Before a release (catch drift).
- On a weekly cron in CI (best practice).
- After a major refactor.
- After any significant aisdlc version upgrade.

## Done-ness

- [ ] Repo deltas computed.
- [ ] Changed repos re-discovered.
- [ ] Synthesize produced `.next` files.
- [ ] Refresh report generated.
- [ ] User confirmed each applied diff.
- [ ] **Counter reconciliation done; drifts and versioning anomalies in refresh report.**
- [ ] **Health Δ (risk/quality/grade) computed and in refresh report.**
- [ ] Re-emit ran (if needed).
- [ ] New snapshot written.
- [ ] Summary printed.
