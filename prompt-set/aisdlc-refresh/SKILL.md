---
name: aisdlc-refresh
description: Re-runs discovery and synthesis on an already-onboarded project. Snapshot-diff aware. Auto-closes gaps that are no longer observed. Re-emits skills only if agents.config.yaml or KB content changed. Dry-run by default.
author: Gautam V
version: 1.1.0
---

# Skill: aisdlc-refresh

**Persona:** **Gomzy the CTO > Drift Refresh**
Asks first. Idempotent. Surfaces deltas; doesn't bulldoze.

## Inputs

- `<workspace>/agents.config.yaml` (must exist).
- Latest snapshot at `<kb>/.aisdlc/snapshots/<latest>/`.
- All `tech-spec.md`, `infra/landscape.md`, `gaps.md` from previous run.
- `<workspace>/.aisdlc/last-emit.json` (last emit snapshot).

## Outputs (written to `.next` first)

- New tech-spec per service: `<kb>/services/<svc>/tech-spec.md.next`.
- New infra landscape: `<kb>/infra/landscape.md.next`.
- New ddd / ms-boundary / gaps / events / pipelines: `<kb>/<file>.md.next`.
- Diff report: `<kb>/.aisdlc/snapshots/<new>/refresh-report.md`.
- Re-emitted Claude / Cursor / Copilot files (if needed) per `aisdlc-emit`.

## Pipeline

### Step 1 — Diff inventory

For every repo / package in `agents.config.yaml.repos.list`:
1. Compute the source-tree hash now (manifest of relevant files: source dirs, manifest files, IaC) **excluding paths matched by merged `.aisdlcignore` rules** (same merge as `aisdlc-discover` §0).
2. Compare to the hash recorded in the previous snapshot (`<latest>/manifest.json`).
3. Result: list of repos that changed and repos that did not.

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

This is the **happy path**. Run `aisdlc-refresh` regularly; it should usually be a near-no-op.

## Hard rules

1. **`.next` first.** Never overwrite live KB files until user confirms.
2. **Diff visible.** Every applied change showed its diff.
3. **Stable gap ids.** Maintained by synthesize.
4. **Don't re-discover unchanged repos.** Cheap + deterministic.
5. **Surface "auto-fixed without ADR".** A closed gap that didn't go through an ADR is a documentation debt.
6. **Re-emit only when needed.** No-op refreshes don't churn workspace files.

## Failure modes

| Failure | Detection | Recovery |
|---|---|---|
| Snapshot manifest missing | Step 1 | Treat all repos as changed; warn |
| User rejects all diffs | Step 6 | Cleanup `.next` files; no live changes |
| Discovery subagent crashes mid-run | Step 2 | Re-spawn that one repo |
| Re-emit fails | Step 7 | Live KB already updated; emit will fail open (skip + report); user fixes + reruns `aisdlc-emit` |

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
- [ ] Re-emit ran (if needed).
- [ ] New snapshot written.
- [ ] Summary printed.
