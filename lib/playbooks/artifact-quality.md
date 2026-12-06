# Artifact-quality rubric (shared)

> Author: Gautam V
> Generic. Used by every role: BA → PRD, PM → PR-FAQ, Arch → arch-spec, LLD → LLD, BE/FE/FS → code, QA → test plan, SDET → automation, SRE → runbook/SLO, Reviewer → PR review, TechWriter → docs, Scrum → sprint plan, Security/Data/DevOps → their artifacts.
>
> **One rubric, eight dimensions, role-specific anchors.** Roles map each dimension to their artifact (the mapping table at the bottom is the contract).

## The 8 dimensions

| # | Dimension | What "good" looks like (any artifact) |
|---|---|---|
| 1 | **Completeness** | Every required section filled. Missing → `N/A — reason` or `Unknown — needs follow-up`. |
| 2 | **Correctness** | Claims are evidence-cited (path:line, gap id, ADR id, metric link). No invention. |
| 3 | **Traceability** | Linked up (driving Jira / OKR / gap / ADR) and down (LLD → PR → tests → telemetry → runbook). Bidirectional. |
| 4 | **Testability** | Every requirement / decision / risk has a verification: a test, a metric, an alert, a rehearsal, or an inspection. |
| 5 | **NFR awareness** | Numeric targets per `agents.config.yaml.nfr.*` and per-service overrides. No "fast / scalable / reliable" prose. |
| 6 | **Compliance & security** | Each regime in `compliance.regimes` addressed (or `N/A — reason`). Threats listed. PII flow named. Audit trail named. |
| 7 | **Operability** | Logs, metrics, traces, alerts, runbook, dashboards, on-call owner — named, not implied. |
| 8 | **Reviewability** | Diff size sane, scope honored, single concern per artifact, change is reversible (or one-way clearly labeled with rollback plan). |

> **Hard rule:** if any dimension is left silent on a deliverable that should address it → ASK before producing. (See `ask-vs-act.md`.)

## Per-dimension scoring

Inline scorecard in every artifact (or in PR description for code):

```
QUALITY (1–5; ✗ = blocker)
  1. Completeness   : ✓✓✓
  2. Correctness    : ✓✓
  3. Traceability   : ✓✓✓
  4. Testability    : ✓✓
  5. NFRs           : ✓
  6. Compliance     : ✓✓✓
  7. Operability    : ✗   ← runbook missing
  8. Reviewability  : ✓✓
```

Any `✗` = block until addressed or waived (per `waivers.md`).

**Also append machine-readably.** Immediately after printing the scorecard, append one JSON line to `<kb>/.kbas/scorecards.jsonl` (create if absent) mapping ✓✓✓/✓✓/✓/✗ to `3/2/1/0`, `N/A` dims omitted, `✗` dims also listed in `blockers`, plus the `session_id` resolved per `implement-stages.md` Stage 1 (reuse the same id as every other role in this task chain, never a fresh one). Also append one line to `<kb>/.kbas/usage-ledger.jsonl` per `implement-stages.md` Stage 5, including the same `session_id` and `model` when known — both ledger rows for one hand-off always carry the same `session_id`. This feeds `project-health.md`'s Quality/Efficiency Index and Task Rollup — see that playbook for the exact schema. Read-only roles skip this (nothing to log).

## Output layers (LLD-0004 — Machine / Engineer / Executive)

Every role writing a numbered artifact prints **two** blocks at hand-off, both derived from the same scorecard + ledger rows above — no separate authoring, no new data collection:

**1. Engineer block** (the ✓/✗ scorecard above) **enriched** with a token/time sub-block when the invoking context exposes it:

```
QUALITY (1–5; ✗ = blocker)
  1. Completeness   : ✓✓✓
  ...
  7. Operability    : ✗   ← runbook missing
  8. Reviewability  : ✓✓
TOKEN/TIME
  In/Out      : 12,040 / 1,820  (or "N/A — host doesn't expose tokens")
  Elapsed     : 4m12s            (or "N/A")
```

**2. Executive block** — business language, **zero** ✓/✗ symbols, **zero** dimension names, **zero jargon** (no "tokens," "scorecard," "dimension"). Cost/time always render — kit defaults (`quality.cost_estimate`/`effort_baseline`, `project-health.md` §Task Rollup) mean there's no config to set first — but always **rounded/banded** (nearest $1, nearest 15 min) and always carry the one-line caveat, never presented as exact:

```
TASK: <artifact title>
WHAT CHANGED: <one sentence, plain language>
TIME SAVED: ~<N>h <M>m  (rough estimate)
COST: ~$<N>  (rough estimate)
RISK: <N new gaps / N open items flagged, not blocking>
CONFIDENCE: <High/Medium/Low — based on traceability links present, per dimension 3>
```

Round, don't pad: `~$0` and `~0h 15m` are honest when the task was genuinely small — don't inflate a trivial change to look impressive. This is the surface a non-engineer stakeholder reads; the Engineer block above remains the surface for the next role picking up the artifact. Neither block replaces the other.

## Role × dimension anchors (the contract)

Each role uses **the same rubric**, anchored to the artifact it owns. Roles MUST cite this table when shipping the artifact.

| Role | Artifact | Completeness | Correctness | Traceability | Testability | NFR | Compliance | Operability | Reviewability |
|---|---|---|---|---|---|---|---|---|---|
| **ba** | PRD / user story | All sections of `templates/prd.md.tmpl` filled | Cites real users, real flows | Linked Jira / OKR / gap | Acceptance criteria are testable | Quantified user/business outcome | Regulatory constraints listed | Success metrics + telemetry plan named | Scope bounded; non-goals listed |
| **pm** | PR-FAQ / roadmap | Customer pain, win, non-goals, alternatives | Market evidence cited | Linked to OKRs / north-star | Launch metrics defined | Capacity / unit-economics targets | Compliance scope acknowledged | Launch / GTM plan | Single decision per doc |
| **tpm** | Cross-team plan | Owners, deps, milestones, risks | RACI, calendars cited | Linked to PRD + LLDs | Milestone exit criteria | Team-level perf budgets | Compliance gates per milestone | Status cadence + escalation path | One slice per plan |
| **arch** | Arch spec / capability map | Domains, capabilities, runways | Diagrams match code (tech-spec) | Links ADRs + DDD + ms-boundary | Each capability has SLO + owner | NFR targets per capability | Compliance touchpoints per capability | Observability per capability | Versioned; supersession explicit |
| **adr** | ADR | All template sections | Options scored 7-dim | Closes gap ids; supersedes prior ADRs | Verification criteria stated | NFR matrix before/after | Compliance impact stated | Rollout + rollback + telemetry | One decision per ADR |
| **lld** | LLD | All template sections | Schemas/sequences match LLD | Linked Jira + ADR + gaps | Test matrix in §9 | Numeric NFR per §8 | §11 compliance per regime | §10 obs map | Anti-patterns to avoid in §15 |
| **bedev / fedev / fsdev** | Code + PR | Match LLD sections | No off-stack invention | PR links LLD/ADR/Jira | Coverage on changed lines ≥ target | Latency/throughput preserved or LLD-stated regression | PII/regimes honored | Logs/metrics/traces/alerts wired | Diff ≤ size limit; LLD-aligned |
| **qa** | Test plan | Suite catalog (7 core + extended) + matrix (Type + Suite + Run frequency) | Risks mapped to tests | Linked to PRD + LLD | Tests executable; defect taxonomy; suite composition documented | Perf/load/soak per LLD | Compliance scenarios covered | Run schedule + CI triggers named | Plan reviewed before code lands |
| **sdet** | Automation suite | Suite layout + CI gates (Smoke → Regression composable) | Tests are deterministic | Tests link to story/LLD + QA suite tags | Coverage % + critical-path %; Smoke zero-flake | Perf gates wired | Compliance regression suite tagged | Flake budget + reporting per suite | Suite review per release |
| **sre** | Runbook + SLOs | Every alert has a runbook | Alerts fire on real failures | Linked to service + LLD | DR / failover rehearsed | SLO + error budget defined | Compliance audit hooks | Owner + on-call schedule + comms | Page → resolve cycle ≤ MTTR target |
| **devops** | IaC / pipeline | Module pinned; envs declared | `plan` matches state | Linked to ADR (infra) | Plan/preview attached to PR | Cost + capacity stated | IAM least-priv; tags required | Drift detector + cost alerts | One module per change |
| **security** | Threat model + review | STRIDE per surface | Findings cite file:line | Linked to LLD/ADR | Mitigations have tests | TLS/secret/PII baselines | Per-regime answer | Detection + response named | Severity-tagged |
| **data** | Schema + migration + access | DDL up+down + indexes | EXPLAIN attached | Linked to LLD | Migration rehearsed | Query latency targets | PII/retention/encryption | Audit + replay path | No edits to shipped migrations |
| **techwriter** | Docs (dev/user) | Task-oriented, complete | Examples runnable | Linked from README + service docs | Doc tests / lint pass | — | Regulated terms accurate | Versioned; deprecation noted | Reviewed by SME |
| **scrum** | Sprint plan / DoR-DoD | Stories meet DoR; DoD defined | Estimates evidence-based | Linked PRD/LLD per story | Acceptance testable | Spike outcomes stated | Compliance work tracked | Risks + impediments logged | Sprint review meets DoD |
| **reviewer** | PR review | Checklist run end-to-end | Each comment cites rule | Verifies LLD/ADR links | Tests + coverage verified | NFR section verified | Hard blocks honored | Obs + runbook checks | Verdict explicit |

## How roles use this (every role MUST do this in 5 lines or fewer)

1. **Before producing**: load `agents.config.yaml.nfr` + `compliance` + `conventions` + relevant `gaps.md` rows.
2. **While producing**: fill the artifact template; address all 8 dimensions for the role's row above.
3. **At hand-off**: print the inline scorecard. Any `✗` → either fix or open a **waiver** (`waivers.md`).
4. **Trace**: every artifact links upward (driver) and downward (next artifact / verification).
5. **One-token rule**: if a dimension is genuinely `N/A`, write `N/A — <reason>` (≤ 6 words). No prose padding.

## Token-efficiency rules (apply everywhere)

- **Cite, don't paraphrase.** A path:line + gap id beats a paragraph.
- **Tables over prose** for structured info.
- **One scorecard per artifact**, not per section.
- **Conditional sections**: skip rendering when `agents.config.yaml` says the dimension doesn't apply (e.g., no `compliance.regimes` → skip §6 in scorecard).
- **`N/A — reason`** is a first-class answer; it's not failure.
- **No re-stating the question** in the answer.
- **No emojis.** No filler like "great question", "let me think", "I hope this helps".

## When the user asks to skip a dimension

Do NOT silently skip. Per `waivers.md`:

1. ASK the user: which dimension, why, owner, revisit date.
2. Record a waiver in the artifact's **§ Waivers** section AND append to `gaps.md` with `Status: WAIVED`.
3. The reviewer role will block any PR that hits a waived dimension without the waiver cited.

## See also

- `waivers.md` — exact protocol for skipping any dimension.
- `nfr-checklist.md` — dimension 5 deep-dive.
- `decision-rubric.md` — used inside ADRs/LLDs for the **option** scorecard (different scope).
- `pre-flight-protocol.md` — dimensions 3 + 6 are loaded here.
- `implement-stages.md` — dimensions 4 + 7 are enforced at Stage 4/5.
- `project-health.md` — rolls every logged scorecard + `gaps.md` into the project-wide Quality/Risk indices, plus Task Rollup / Role ROI (LLD-0004).
