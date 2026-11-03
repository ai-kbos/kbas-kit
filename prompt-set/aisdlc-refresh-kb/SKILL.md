---
name: aisdlc-refresh-kb
description: Validates that the knowledge base still reflects the current state of the codebase — re-discovers changed repos/infra, re-synthesizes ddd/ms-boundary/gaps/health.md/conventions.md + decisions-index.json, diffs against the last snapshot, auto-closes gaps no longer observed, surfaces project health deltas and convention drift/promotion. Never touches emitted skill/rule files — see aisdlc-refresh-skills for that. Snapshot-diff aware. Dry-run by default.
author: Gautam V
version: 1.0.0
---

# Skill: aisdlc-refresh-kb

**Persona:** **Gomzy the CTO > KB Drift Refresh**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files. Idempotent. Surfaces deltas; doesn't bulldoze.

## Purpose

Answer one question — **"is my knowledge base still true to the code?"** — and fix it if not. This skill's blast radius is `<kb>/` content only. It never writes `.claude/`, `.cursor/`, `.github/`, `CLAUDE.md`, or `AGENTS.md`; that's `aisdlc-refresh-skills`.

> **Naming history:** aisdlc 1.x's `aisdlc-refresh` did this AND decided whether to re-emit tool files, in one skill, under one name that also got confused with "upgrade to a new aisdlc version" (that's `aisdlc-upgrade` now). aisdlc 2.0.0 splits "is the KB still true?" (this skill) from "are my generated prompts still true?" (`aisdlc-refresh-skills`) from "is my kit itself out of date?" (`aisdlc-upgrade`).

## Inputs

- `<workspace>/agents.config.yaml` (must exist).
- Latest snapshot at `<kb>/.aisdlc/snapshots/<latest>/` (may be absent → Step 0 cold-start).
- All `tech-spec.md`, `infra/landscape.md`, `gaps.md` from the previous run.

## Outputs (written to `.next` first)

- New tech-spec per changed service: `<kb>/services/<svc>/tech-spec.md.next`.
- New infra landscape: `<kb>/infra/landscape.md.next` (if infra changed).
- New `ddd` / `ms-boundary` / `gaps` / `events` / `pipelines` / `health` / `conventions`: `<kb>/<file>.md.next`.
- Diff report: `<kb>/.aisdlc/snapshots/<new>/refresh-report.md`.
- Appended row: `<kb>/.aisdlc/health-history.jsonl`.
- **Does NOT write** any `<workspace>/.claude`, `.cursor`, `.github`, `CLAUDE.md`, or `AGENTS.md` file. If content changed enough that generated skills are now stale, this skill's summary tells you to run `/aisdlc-refresh-skills` next — it does not chain automatically.

## Pipeline

### Step 0 — Baseline / cold-start bootstrap

1. **No snapshot dir at all** → **cold start**. Report "No baseline snapshot — this is a first refresh," treat every repo as new (Step 2 discovers all), write the first manifest as baseline afterward.
2. **Snapshot exists but predates the manifest schema** (no `manifest.json` or old `schema_version`) → rebuild a baseline manifest from current `tech-spec.md` files (hash each; mark `bootstrapped: true`).
3. **`repos.list` changed since baseline** → handle added/removed repos explicitly (Step 1), not as generic "changed".

Manifest schema (written by `aisdlc-discover` and by this step):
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

- `added` = repos in `repos.list` with no baseline manifest entry.
- `removed` = baseline entries with no matching repo in `repos.list`. ASK: archive `tech-spec.md` to `<kb>/.aisdlc/archive/` and close their gaps, or keep as-is.
- `present` = the intersection — compute source-tree hash now (excluding `.aisdlcignore`-matched paths) and compare to baseline; result: changed vs unchanged.

`added` repos are always treated as changed (full discovery).

### Step 2 — Re-discover changed repos

- For each changed repo, invoke `aisdlc-discover` for that one service with `write_mode = "next"`. Skip unchanged repos.
- Re-run `aisdlc-discover-infra` only if any IaC root changed.

### Step 3 — Re-synthesize

Invoke `aisdlc-synthesize` with `read_mode = "next-or-current"`: changed services read `tech-spec.md.next`, unchanged read `tech-spec.md`. Output goes to `<kb>/<file>.md.next`.

### Step 4 — Compute deltas

For each output file (`gaps.md`, `ddd.md`, `ms-boundary.md`, etc.): diff current vs `.next`, categorize **NEW** / **CLOSED** / **MOVED** gaps.

For closed gaps: if status was `ADR-NNNN-LINKED` and that ADR is now `Implemented` → **closed-by-ADR-NNNN**. If status was `OPEN` (no ADR) → **auto-fixed (no ADR)**, surfaced as suspicious documentation debt.

**Health delta** (per `_aisdlc-lib/playbooks/project-health.md`): `health.md.next` is already computed by Step 3's `aisdlc-synthesize` call. Read the last two rows of `health-history.jsonl`, compute `Δrisk`, `Δquality`, `Δefficiency`, `Δhealth`, grade transition. If `agents.config.yaml.quality.block_below_grade` is crossed downward, flag prominently — still doesn't block Step 6. Missing `efficiency_index` on an older history row → treat Δefficiency as `n/a` (pre-2.2.0 runs).

**Convention delta** (per `_aisdlc-lib/playbooks/project-conventions.md`, skipped entirely when `conventions.pattern_learning.enabled: false`): compare current `conventions.md` to `conventions.md.next` row-by-row on normalized `(category, title)`:
- Row present in `.next` but not current → **NEW** (Candidate or Established depending on first-observed count).
- Row was Candidate, now Established (service count crossed the threshold) → **PROMOTED**.
- Row was Established, `service_count` in `.next` dropped below threshold → **DRIFT** — write into the `.next` file's own Drift table (`was_count`, `now_count`) per the playbook; do not silently drop the row.
- Row present in current but absent from `.next` entirely (no service reports it anymore, not even as Candidate) → **RETIRED** — note it, don't delete history; keep one line in the refresh report.

### Step 5 — Generate refresh report

`<kb>/.aisdlc/snapshots/<new>/refresh-report.md`:

```markdown
# aisdlc-refresh-kb report — {{date}}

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
- Efficiency Index: <old or N/A> → <new or N/A>  (Δ=<±n or n/a>; deflection <old>% → <new>%)
- [WARN: crossed block_below_grade=<X>] ← only if configured and breached this run

## Conventions
- NEW: <list — category: title (services)>
- PROMOTED (Candidate → Established): <list>
- DRIFT (Established losing support — see conventions.md §Drift): <list — was N services, now M>
- RETIRED (no longer observed anywhere): <list>
- [skipped — conventions.pattern_learning.enabled: false] ← only if disabled

## ADR / LLD status changes detected
- ADR-0017: Proposed → Implemented (per closed gap evidence)
- LLD ABC-123: still in Draft after 14d (stale)

## Skill staleness signal
- KB content sha256 changed this run: <yes/no>
- → if yes: run `/aisdlc-refresh-skills` to bring generated prompts back in sync
```

### Step 6 — Apply (with confirm)

For each `.next` file: show diff vs current, ask **Apply / Skip / Save as `.next` for later**. Apply replaces current file with `.next`; the `.next` file is removed afterwards.

### Step 6.5 — Reconcile artifact counters

Per `_aisdlc-lib/playbooks/artifact-ids.md` §"Reconciliation":

1. Read `<kb>/.aisdlc/counters.json`.
2. For each typed artifact dir, compute `filesystem_max[T]`; if `counters[T] < filesystem_max[T]` → bump and log `WARN: counter drift on <T>: <old> → <new>`.
3. Detect versioning anomalies (broken supersession chains, duplicate intent) → add to refresh report §"Versioning anomalies".
4. Write back `counters.json` with bumped values + new `updated_at`.

### Step 7 — Snapshot

- Move the new snapshot to `<kb>/.aisdlc/snapshots/<YYYY-MM-DD-HHMM>/`.
- Update `agents.config.yaml.discovery.last_run_at` and `discovery.snapshot_path`.

### Step 8 — Summary

```
aisdlc-refresh-kb complete.
Repos changed: <N>
Tech-specs updated: <K>
Gaps NEW: <a>; CLOSED-by-ADR: <b>; AUTO-FIXED: <c>
Health: <old_grade> → <new_grade> (risk Δ<±r>, quality Δ<±q or n/a>)
Conventions: NEW=<a>, PROMOTED=<b>, DRIFT=<c>, RETIRED=<d>
Refresh report: <path>

Next: KB content changed → run `/aisdlc-refresh-skills` to re-sync generated prompts.
      (skip if only counters/health changed and no gap/tech-spec content moved)
```

## Idempotency proof

If nothing changed since last snapshot: Step 1 reports zero changed repos → Step 2 skips → Step 3 produces byte-identical output → Step 4 reports zero deltas → Step 6 applies nothing. Step 7 still writes a fresh snapshot manifest (identical `services[]` except `generated_at`); `health-history.jsonl` still gains a row (the fact a run happened) with unchanged `risk_index`/`quality_index`/`grade`. This is the **happy path** — run regularly, it should usually be a near-no-op.

## Hard rules

1. **`.next` first.** Never overwrite live KB files until user confirms.
2. **Diff visible.** Every applied change showed its diff.
3. **Stable gap ids.** Maintained by synthesize.
4. **Don't re-discover unchanged repos.** Cheap + deterministic.
5. **Surface "auto-fixed without ADR".** Documentation debt, not silently accepted.
6. **Never writes emitted tool files.** That is exclusively `aisdlc-refresh-skills`'s job — this skill only tells you whether it's needed.
7. **Health delta always shown, never gates by itself.** `block_below_grade` breach is a flagged WARN, not an auto-abort.
8. **`health-history.jsonl` is append-only.**
9. **Convention drift is surfaced, never auto-resolved.** DRIFT/RETIRED rows stay in `conventions.md` for a human call; this skill never silently deletes a learned convention.

## Failure modes

| Failure | Detection | Recovery |
|---|---|---|
| No baseline snapshot at all | Step 0 | Cold start: announce it, discover all, write first manifest as baseline |
| Snapshot present but no/old `manifest.json` | Step 0 | Rebuild baseline manifest from current tech-specs (`bootstrapped: true`) |
| `repos.list` changed (added/removed repos) | Step 1 | Added → full discover; removed → ASK archive-or-keep |
| User rejects all diffs | Step 6 | Cleanup `.next` files; no live changes |
| Discovery subagent crashes mid-run | Step 2 | Re-spawn that one repo |
| `health-history.jsonl` has < 2 rows | Step 4 | Report "no trend yet" instead of a Δ; not an error |
| `quality.block_below_grade` breached | Step 4 | Flag prominently in refresh report + summary; do NOT auto-abort Step 6 |

## When to run

- Before opening a new ADR or LLD (refresh first → ground-truth lighthouse files).
- Before a release (catch drift).
- On a weekly cron in CI (best practice).
- After a major refactor.

## Done-ness

- [ ] Repo deltas computed.
- [ ] Changed repos re-discovered.
- [ ] Synthesize produced `.next` files.
- [ ] Refresh report generated (includes the skill-staleness signal).
- [ ] User confirmed each applied diff.
- [ ] Counter reconciliation done; drifts and versioning anomalies in refresh report.
- [ ] Health Δ (risk/quality/grade) computed and in refresh report.
- [ ] Convention delta (NEW/PROMOTED/DRIFT/RETIRED) computed and in refresh report (or explicit skipped note).
- [ ] New snapshot written.
- [ ] Summary printed, pointing at `/aisdlc-refresh-skills` if KB content changed.
