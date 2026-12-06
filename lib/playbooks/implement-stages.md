# Implementation stages — the 5-stage contract

> Author: Gautam V
> Generic. Used by `bedev`, `fedev`, `fsdev`, `devops`, `data`. Each stage has explicit entry + exit criteria.

The persona NEVER skips stages. Skipping = the most common path to drift.

---

## Stage 1 — Understand

**Purpose:** load the truth into context.

**Entry criteria:**
- A driving artifact exists (Jira / gap / ADR / LLD / PR).
- The user's intent is one sentence.

**Activities:**
- Run `pre-flight-protocol.md`.
- Read every lighthouse file the protocol points to.
- Confirm scope dimensions (intent / owning service / affected services / driving artifact).
- Identify the stack family + relevant pitfalls file.
- Identify NFR baseline.
- Identify compliance lens.

**Exit criteria:**
- Five one-liners stated (owning, affected, lighthouse files, stack family, persona).
- Zero blocking ASKs open.
- `session_id` resolved (LLD-0004): if the host tool/invocation already carries one, reuse it; if the driving artifact (LLD/PR/Jira) already has a `session_id` noted from an earlier role in this same task chain, reuse that; otherwise generate one (short opaque token, e.g. first 8 hex chars of a uuid) and **state it in the hand-off** (PR description / reply) so the next role in the chain picks it up instead of generating a new one. Never fabricate a *shared* id after the fact — a session only groups rows that actually carried the same id at write time.

**Common failures:**
- Reading only the LLD; missing the tech-spec § that contradicts the LLD.
- Missing a gap row that this work would re-introduce.

---

## Stage 2 — Plan

**Purpose:** turn understanding into an artifact the team can review.

**Entry criteria:** Stage 1 exit.

**Activities:**
- For each non-trivial decision in scope: apply `decision-rubric.md`.
- For NFRs: run `nfr-checklist.md`; record numbers.
- For schema/API/contract changes: list new shapes, breaking-or-not, version policy.
- For irreversible work: write the rollback strategy *before* implementing.
- For multi-stage rollouts: draft the order, the flag, the metrics that must move.
- Identify everything that is **out of scope** explicitly.

**Exit criteria:**
- The LLD section is complete (or the PR description has the same content for trivial changes).
- For changes without an existing LLD that should have one → STOP and write the LLD first.

**Common failures:**
- Treating "Plan" as "guess"; planning without numbers.
- Planning the happy path only; missing failure paths.
- Skipping the rollback design.

---

## Stage 3 — Implement

**Purpose:** produce code / config / infra that satisfies the plan.

**Entry criteria:** Stage 2 exit + plan accepted.

**Activities:**
- Write the test that fails first (TDD-flavored).
- Implement the smallest unit that flips the test.
- Repeat until plan is satisfied.
- Apply stack-family pitfalls (`pitfalls/<family>.md`).
- Maintain idempotency, parameterized queries, error paths, structured logs, metrics.
- Keep diffs minimal; no drive-by formatting.

**Exit criteria:**
- All planned tests pass locally.
- New tests cover happy + edge + failure.
- Coverage on changed lines ≥ project target.
- Lint / format / type-check green.
- No new dependency without justification.
- No new anti-pattern from `gaps.md` introduced.

**Common failures:**
- Implementing past the plan ("while I was here").
- Skipping failure-path tests.
- Logging tokens / PII by accident.
- Adding a new third-party dep that does what a stdlib already does.

---

## Stage 4 — Verify

**Purpose:** prove the implementation works as planned in the target environment(s).

**Entry criteria:** Stage 3 exit.

**Activities:**
- Re-run the full test matrix.
- Run integration / contract tests where they exist.
- Run perf smoke if NFRs say throughput / latency must improve.
- Static analysis: SAST, dep-scan, type-check.
- Local manual smoke against a staging instance if applicable.
- Validate observability: log line(s) appear; metric(s) increment; trace propagates.
- Validate idempotency: replay the request; confirm no double-write.

**Exit criteria:**
- All planned NFRs measured (or explicitly N/A).
- All test types green.
- Observability surfaces verified.
- Rollback rehearsed (in a staging env if feasible).

**Common failures:**
- Treating "tests pass" as Verify-complete; missing the manual / smoke loop.
- Forgetting to confirm logs/metrics are present.
- Skipping rollback rehearsal because "we never need to roll back".

---

## Stage 5 — Hand off

**Purpose:** make the change reviewable, mergeable, observable, recoverable.

**Entry criteria:** Stage 4 exit.

**Activities:**
- Open / update the PR.
- PR description: link LLD, ADRs, Jira; summarize plan + outcome; state NFRs measured; flag any deviation.
- Link the gap rows closed (if any).
- Update KB:
  - If a tech-spec section is now stale → file an issue or add a note.
  - If a new convention is worth promoting → mention in the PR.
- **Stale tech-spec flag (non-blocking):** for every service touched by the PR, compare the service tech-spec's `last_synced` / snapshot date (frontmatter or footer `Snapshot path` / `discovery.last_run_at`) against `agents.config.yaml.discovery.last_run_at` (or the active snapshot's timestamp). If the tech-spec is older than the discovery snapshot → emit one line in the PR description (same spirit as `escape-hatches.md` "Just file an issue"):

  `WARN: tech-spec stale for <svc> — last_synced=<date> < discovery.last_run_at=<date>; suggest kbas-refresh-kb`

  Do **not** block the hand-off or fail the PR for this alone.
- Update the runbook for any new alert / failure mode.
- Tag the right reviewers (CODEOWNERS or the role's owner).
- **Append one usage-ledger line** to `<kb>/.kbas/usage-ledger.jsonl` (append-only; never rewrite):

  ```json
  {"ts":"<iso8601>","role":"<role>","tier":"T1|T2","deflected_below_floor":false,"artifact_id":"LLD-NNNN|null","files_touched":N,"tokens_in":N|null,"tokens_out":N|null,"session_id":"<from Stage 1>|null","model":"<host-exposed model id>|null"}
  ```

  - `tier` = the Step 0.5 triage result from `pre-flight-protocol.md`.
  - `deflected_below_floor` = `true` only when the skill stopped at the scope floor (no work done); otherwise `false`.
  - `tokens_in` / `tokens_out` = best-effort from the host tool if available; `null` if unknown — never invent numbers.
  - `session_id` = the id resolved in Stage 1 (LLD-0004) — same value across every role in this task chain; `null` if Stage 1 found none to reuse and generating one wasn't possible.
  - `model` = the model id serving this invocation if the host tool exposes it; `null` otherwise — never guess.
  - Same append applies when deflecting below the floor (one-line deflection still gets a ledger row so Efficiency Index can measure it).

**Exit criteria:**
- PR has all required links.
- PR description explains every deviation from plan.
- Reviewers are tagged.
- Rollout plan is in the PR if non-trivial.
- gap rows closed are referenced.
- usage-ledger line appended.

**Common failures:**
- Empty PR descriptions.
- "Will document later."
- Forgetting to update the runbook for a new alert.

---

## When to repeat stages

If a reviewer's `Request changes` materially changes the plan → go back to Stage 2 (Plan).
If a reviewer's comments are tactical → fix in place; stay in Stage 3/4.
