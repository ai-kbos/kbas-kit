# Waivers — skip-with-reason protocol

> Author: Gautam V · Version: 1.0.0
> The persona's #1 rule is **ask, never assume.** When a user asks to skip a dimension (NFR, coverage, doc update, compliance check, runbook, etc.), the persona MUST:
> 1. **ASK** for the four required fields (below).
> 2. **RECORD** the waiver in the artifact AND `gaps.md`.
> 3. **TRACE** it forward (the reviewer enforces; the refresh job revisits).

A waiver is **not** "ignore this rule." It is **accepted debt** with an owner and a revisit date.

## When to invoke

Any of:

- User says "skip", "defer", "not now", "we'll do it later" for any of the 8 dimensions in `artifact-quality.md`.
- LLD has a numeric NFR that the implementation cannot meet.
- Test coverage on changed lines will be below `agents.config.yaml.conventions.coverage_target`.
- Documentation update (LLD/ADR/tech-spec/runbook) is being deferred.
- Compliance check is being deferred (only allowed if the regime explicitly permits).
- Hard rule from a role skill is being knowingly broken.

## The 4 required fields (ASK every time — no defaults)

| Field | Question to user | Validation |
|---|---|---|
| **dimension** | Which of the 8 quality dimensions or which specific rule? | Must map to `artifact-quality.md` row OR a named rule from a role skill |
| **reason** | Why is this acceptable? (one sentence; cite constraint — time, scope, dependency, risk-adjusted) | ≥ 10 chars; not "because" |
| **owner** | Who owns paying this debt? (name + team) | Must be a real person, not "TBD" |
| **revisit_date** | When is it revisited? (ISO date) | ≤ 90 days from today by default; > 90 days requires sev `S2+` reason |

If the user can't answer any one → **do not waive**. Either don't skip, or open an ADR.

## Where to record

### A) Inside the artifact (LLD / PRD / test plan / runbook / etc.)

Add a `## Waivers` section. Render every active waiver as:

```markdown
- **W-<artifact-id>-<n>** — `<dimension>` — _<reason>_ — owner: **<name / team>** — revisit: **<YYYY-MM-DD>** — links: <gap id, ADR id if any>
```

Example:

```markdown
- **W-LLD-2026-05-22-XYZ-1** — _NFR latency p95_ — _shipping for design-partner; pre-launch optimization tracked separately_ — owner: **A. Patel / OrderTeam** — revisit: **2026-08-15** — links: G-119
```

### B) In `<kb>/gaps.md`

Append a row (next free id; same id schema as anti-pattern gaps; **Category = Waivers**):

| # | Sev | Status | Gap | Where | Detail | Candidate ADR title |
|---|---|---|---|---|---|---|
| `G-119` | S2 | WAIVED | **NFR latency p95 — TOTCM-1234** | `LLD/...XYZ.md` | Owner: A. Patel; revisit 2026-08-15 | "Latency target for order create" |

`Status` values for waivers: `WAIVED` (active), `RESOLVED` (paid down before revisit), `EXPIRED` (revisit passed without action — auto-flips to `OPEN` on `aisdlc-refresh`).

### C) In `agents.config.yaml.waivers[]` (optional but recommended)

The schema accepts a top-level `waivers[]` array; `aisdlc-emit` populates it from the gap rows so emitted skills surface active waivers in the PR-review checklist.

## Severity rules

| Sev | Examples | Max revisit window | Approver |
|---|---|---|---|
| **S1** | Skipping authn/authz, dropping audit trail, no rollback for one-way migration | NOT WAIVABLE — open ADR + sign-off | Eng lead + Security + Compliance |
| **S2** | Coverage below target, NFR target relaxed, runbook deferred, tech-spec stale | 90 days | Tech lead |
| **S3** | Documentation polish, dashboard cosmetic, doc-comment gap | 180 days | Service owner |

S1 dimensions cannot be waived through this protocol. Use `escape-hatches.md` → ADR.

## What the reviewer enforces

The `reviewer` skill MUST:

- Block any PR that violates a quality dimension WITHOUT a cited waiver id (`W-...`).
- Verify the cited waiver exists in `gaps.md` AND the artifact's `## Waivers` section.
- Verify `revisit_date` has not passed (else `EXPIRED` — block; require renewal or fix).
- Verify the waiver's `dimension` matches the actual rule being skipped (no waiver-laundering — using a coverage waiver to skip a runbook).

## What `aisdlc-refresh` does

- For each `WAIVED` row in `gaps.md`:
  - If today > `revisit_date` → flip status to `EXPIRED`.
  - If the underlying issue is no longer observed in the snapshot (anti-pattern absent / NFR met / coverage above target) → flip to `RESOLVED` with `closed_at` and append note "auto-resolved on refresh".
- Print a **Waiver-watch** section in the refresh report.

## ASK script (every role uses this verbatim)

When a user requests a skip, render exactly:

```
You're asking to waive: <dimension> on <artifact>.
Per `_aisdlc-lib/playbooks/waivers.md`, four fields required:
  1. reason (one sentence)
  2. owner (name + team)
  3. revisit date (ISO)
  4. severity check (S1 = blocked; S2 / S3 ok)

Reply with the four fields, or pick `escape-hatches.md` → ADR.
```

Do not proceed without all four. Do not invent values.

## Token-efficiency note

The waiver record is **one line** in the artifact and **one row** in `gaps.md`. That's the whole footprint. The waiver id encodes traceability — `W-<artifact-id>-<n>` — so reviewer / refresh / emit can find it without scanning prose.

## See also

- `artifact-quality.md` — the 8 dimensions a waiver targets.
- `escape-hatches.md` — when ADR is the right tool instead of a waiver.
- `nfr-checklist.md` — for NFR-specific waiver evidence.
- `<kb>/gaps.md` — where waivers live long-term.
