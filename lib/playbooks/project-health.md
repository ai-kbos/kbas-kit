# Project health scoring (shared)

> Author: Gautam V
> Generic. Consumed by `kbas-synthesize` (compute + render) and `kbas-refresh-kb` (delta + trend). Read by `arch`, `scrum`, `reviewer`, and any role that needs a one-glance risk/quality signal.

## Why

`gaps.md` and per-artifact scorecards (`artifact-quality.md`) are rich but per-row / per-artifact. Nobody can answer "is this project getting better or worse?" from them at a glance. This playbook defines two indices — **Risk Index** and **Quality Index** — rolled into one **Health Grade**, computed from data that already exists, no new discovery required.

**Explicitly a heuristic, not a certification.** It exists to spot trend and direction, not to gate releases by default (see `agents.config.yaml.quality.block_below_grade`, off unless the team opts in).

## Inputs (all already produced by other skills)

| Source | What's read |
|---|---|
| `<kb>/gaps.md` | Open/closed/waived gap rows, severity, category (Architecture/Service-level/Frontend/Data/Infra-DevOps/Security/Compliance/**Agentic-AI**), `where` (blast radius) |
| `<kb>/.kbas/counters.json` | `G` count (sanity cross-check) |
| `agents.config.yaml.waivers[]` | Waived dimensions, expiry |
| `<kb>/.kbas/snapshots/<latest>/manifest.json` | Per-service `lines` (size normalization) |
| `<kb>/.kbas/scorecards.jsonl` | Append-only ledger of every artifact's 8-dim scorecard (see below) |
| `<kb>/.kbas/usage-ledger.jsonl` | Append-only per-invocation usage (tier, deflection, tokens) — feeds Efficiency Index |
| `agents.config.yaml.quality.*` | Optional weight/threshold overrides |

## The scorecard ledger (`<kb>/.kbas/scorecards.jsonl`)

`artifact-quality.md` §"Per-dimension scoring" already requires every role to print an inline scorecard at hand-off. This playbook adds one line: **also append it as JSON** so it becomes machine-readable history, not just a chat transcript. One line per artifact hand-off (append-only, never rewritten):

```json
{"ts":"2026-07-06T10:00:00Z","artifact_id":"LLD-0042","type":"LLD","service":"otc-order-service","session_id":"sess-7f2a","dims":{"completeness":3,"correctness":2,"traceability":3,"testability":2,"nfr":1,"compliance":3,"operability":0,"reviewability":2},"blockers":["operability"]}
```

- `dims.<name>` = count of `✓` (0–3). A dimension scored `✗` is `0` **and** listed in `blockers`.
- `N/A — reason` dimensions are omitted from `dims` (not counted as 0, not counted as pass — excluded from the denominator for that artifact).
- `session_id` (optional, nullable) — opaque run identifier shared across a multi-artifact task (e.g. LLD→code→review). Feeds Task Rollup below. `null` when the invoking tool exposes no session boundary — that row is simply excluded from session-grouped rollups, never guessed.
- Any role writing a numbered artifact appends this line as its final step, after printing the human-readable scorecard. Read-only roles (`aisdlc-guide`, etc.) never write to it.

## Risk Index (0–100, higher = worse)

Per service, then rolled up project-wide:

1. `raw = Σ severity_weight(sev)` over gap rows with `Status` in `{OPEN, ADR-DRAFTING, ADR-NNNN-LINKED}` scoped to that service's `where`.
   - Default weights (`agents.config.yaml.quality.severity_weights`): `S1=9, S2=3, S3=1`.
   - `WAIVED` rows count at **25%** of their weight (accepted risk, not zero risk).
   - `EXPIRED` waivers count at full weight (the waiver lapsed — treat as OPEN).
2. `size_factor = max(1, lines / quality.size_normalization_loc)` — default `size_normalization_loc = 10000`. Larger services absorb more absolute gap weight before the index climbs.
3. `service_risk = min(100, round(raw / size_factor * quality.risk_scale))` — default `risk_scale = 4`.
4. **Project Risk Index** = weighted mean of `service_risk` across services, weighted by `lines` (bigger services dominate, as they should).
5. Bucket: `0–20 Low` · `21–40 Moderate` · `41–70 High` · `71–100 Critical`.

Cross-context / architecture-category gaps (no single `where`) are folded into the project-wide raw sum directly, not attributed to one service.

## Quality Index (0–100, higher = better)

Computed from `scorecards.jsonl` entries within the **current snapshot window** (since the last `kbas-refresh-kb` snapshot; falls back to "all time" on first run):

1. For each of the 8 dimensions, `dim_score = mean(dims.<name>) / 3 * 100` across all logged entries where that dimension isn't `N/A`.
2. `Quality Index = mean(dim_score across 8 dimensions)`.
3. **Blocker penalty**: each `blockers[]` entry not covered by an active (non-expired) waiver subtracts `quality.blocker_penalty` points (default `5`) from the index, floor `0`.
4. If `scorecards.jsonl` has **zero entries in the window** → report `Quality Index: N/A — no artifacts logged this window` and fall back to Health Grade = Risk-only (see below).

## Health Grade

```
health = clamp(0, 100, Quality Index - Risk Index * quality.risk_weight_in_health)
```

Default `risk_weight_in_health = 0.5`. If Quality Index is `N/A`, `health = clamp(0, 100, 100 - Risk Index)`.

| Grade | Range |
|---|---|
| A | ≥ 90 |
| B | ≥ 75 |
| C | ≥ 60 |
| D | ≥ 40 |
| F | < 40 |

## Efficiency Index (0–100, higher = better token ROI)

Computed from `usage-ledger.jsonl` entries within the **current snapshot window** (same window as Quality Index). Proves the scope-floor + tiered-pre-flight are saving tokens — not a claim, a trend line.

### The usage ledger (`<kb>/.kbas/usage-ledger.jsonl`)

Append-only, one line per role hand-off **or** below-floor deflection (see `implement-stages.md` Stage 5 and `scope-floor.md`):

```json
{"ts":"2026-07-09T16:00:00Z","role":"bedev","tier":"T1","deflected_below_floor":false,"artifact_id":"LLD-0042","files_touched":3,"tokens_in":12000,"tokens_out":1800,"session_id":"sess-7f2a","model":"claude-sonnet-4.5"}
```

- `tier` ∈ `{T1, T2}` or omitted when `deflected_below_floor: true`.
- `tokens_in` / `tokens_out` may be `null` when the host tool does not expose them — never invent.
- `session_id` (optional, nullable) — same opaque run id as the scorecard row above; groups multi-role hand-offs into one Task Rollup.
- `model` (optional, nullable) — model id that served this invocation, if the host tool exposes it. `null` just means per-model precision isn't available for this row — it still prices via `quality.cost_estimate.blended_rate_per_1k_tokens_usd` (see §Task Rollup; never guess *which* model ran, but never withhold a cost figure either).
- Seeded empty by `kbas-generate` Phase 0 alongside `scorecards.jsonl`.

### Formula

1. `deflection_rate = count(deflected_below_floor=true) / max(1, total_rows) * 100`.
2. `tokens_per_artifact` = mean(`tokens_in + tokens_out`) over rows where `artifact_id` is non-null and both token fields are non-null. If fewer than 3 such rows → `N/A`.
3. `t1_share = count(tier=T1) / max(1, count(tier in {T1,T2})) * 100`.
4. **Efficiency Index** (when tokens available):

   ```
   efficiency = clamp(0, 100,
     0.4 * deflection_rate
   + 0.3 * t1_share
   + 0.3 * token_score)
   ```

   where `token_score = clamp(0, 100, 100 - (tokens_per_artifact / quality.efficiency_token_baseline) * 100)` and default `efficiency_token_baseline = 50000` (tokens per artifact hand-off considered "expensive").

5. If `usage-ledger.jsonl` has **zero entries** → `Efficiency Index: N/A — no usage logged this window`. Does **not** affect Health Grade (Efficiency is reported alongside, not folded in — keeps Health Grade comparable to pre-2.2.0 runs).

### Why not fold into Health Grade

Health Grade answers "is the codebase getting safer/better?". Efficiency Index answers "are we spending AI tokens wisely?". Mixing them would let a team game the grade by deflecting everything. Keep them separate; both appear in `health.md` and both trend in `health-history.jsonl`.

## Task Rollup (per `session_id`) — LLD-0004

Answers, **in business language**, "what did this whole task (LLD → code → review) cost, and how much time did it save?" — a unit above the single-artifact scorecard. Deliberately **guesstimate-grade**: a directional ROI signal for a CTO/finance read, not an audited invoice. Works out of the box with kit defaults; a team never has to enumerate every model anyone might use or fill in every role before seeing a number.

1. Group `usage-ledger.jsonl` rows by `session_id` (rows with `session_id: null` are excluded — never grouped by guesswork). `scorecards.jsonl` rows carry the same `session_id` for cross-reference (e.g. "which artifacts closed this session") but don't feed the arithmetic below — cost/time are usage-ledger-derived only.
2. Per session: `tokens_total = Σ(tokens_in + tokens_out)` over rows with non-null token fields; `role_sequence` = ordered list of distinct `role` values by `ts`; displayed as that array joined by the rendering template (e.g. "lld → bedev → reviewer"), not a new field.
3. **`cost_usd`** — one rate per row: use `quality.cost_estimate.model_pricing_overrides[model]` if that specific model is listed (advanced, optional precision); otherwise **every row** uses `quality.cost_estimate.blended_rate_per_1k_tokens_usd` (kit default `0.006`, always present). There is no per-model enumeration requirement and no `N/A` cost case — rows with `tokens_in`/`tokens_out` present always price; rows with `null` tokens are simply excluded from the sum, not zeroed.
4. **`time_saved_minutes`** — sum `quality.effort_baseline.minutes_by_role[role]` (kit default table, or `default_minutes` — default `90` — for an unlisted role) once per **distinct role** in the session, then subtract `actual_minutes` **once** (not per role), where `actual_minutes = (max(ts) - min(ts)) / 60` across the session's rows. Always computed; a role's baseline is a guesstimate by design, not a claim of precision — kit defaults deliberately lean toward the worst case (context-switching, review/rework, not just keyboard time) so time-saved is never overstated by an optimistic baseline.
5. **Business-language rounding (hard rule):** display cost rounded to the nearest whole dollar (or `<$1` below that) and time rounded to the nearest 15 minutes (shown as "~1h 15m", never "75.38 minutes"). False precision is worse than a round number — this is a ballpark, say so in the display, not just in a footnote.
6. **Determinism rule (hard):** the underlying sums are **exact arithmetic**, computed via a deterministic tool (e.g. `jq`, `node -e`), never hand-summed in prose by the rendering model — only the *display* is rounded for readability, the arithmetic itself is exact. Required once a session or window exceeds ~20 rows.
7. **Zero `session_id` rows anywhere in the ledger** → Task Rollup section is omitted entirely from `health.md` (not rendered as an empty table) — same graceful-degradation discipline as Quality/Efficiency Index. (Unlike cost/time-saved, this is a real "no data" case, not a config gap — there's always a default rate/baseline, so once `session_id` data exists, every row prices.)

## Role ROI (per role) — LLD-0004

Answers "which role is spending the most tokens, and producing how many artifacts?" — surfaces where to tune scope-floor or prompts.

1. Group `usage-ledger.jsonl` rows by `role`.
2. Per role: `artifact_count` = count of distinct non-null `artifact_id`; `tokens_per_artifact` = mean(`tokens_in + tokens_out`) over that role's rows with non-null tokens (same `N/A`-if-fewer-than-3 rule as the project-wide Efficiency Index).
3. Sort descending by total tokens spent. This table does **not** attempt a "reworked" or "accepted-without-rework" column in this version — that requires a reviewer-side event log that doesn't exist yet (tracked as a follow-up, not invented here).

## Output: `<kb>/health.md`

Rendered by `kbas-synthesize` from `_kbas-lib/templates/health.md.tmpl` (KB-override resolvable like any other template). Contains: headline grade + Risk/Quality/Efficiency indices, per-service breakdown table, top risk contributors (gaps driving the score, by weight), quality dimension breakdown (which of the 8 dims is weakest), efficiency breakdown (deflection rate, T1 share, tokens/artifact), Task Rollup + Role ROI (when `session_id` data exists), and a trend line once `kbas-refresh-kb` has run ≥ 2 times.

## Output: `<kb>/value-report.md` (on-demand) — LLD-0004

Plain-English, non-tech export rendered **on demand** from the same ledgers (never auto-committed to the KB repo — it's a point-in-time snapshot, not a living artifact; no artifact id, no frontmatter). From `_kbas-lib/templates/value-report.md.tmpl`. Business language throughout — "hours saved," "cost," "confidence" — zero jargon, zero ✓/✗ symbols, zero fake precision (rounded per the Task Rollup display rule above). Carries one caveat line: "Rough, directional estimate — not an invoice." Not hidden in a footnote, not repeated per figure.

## Trend (`<kb>/.kbas/health-history.jsonl`)

Append-only, one line per `kbas-synthesize` or `kbas-refresh-kb` run:

```json
{"ts":"2026-07-06T10:00:00Z","risk_index":34,"quality_index":78,"efficiency_index":62,"health":61,"grade":"C","snapshot":"2026-07-06-1000","deflection_rate":18,"tokens_per_artifact":22000}
```

`kbas-refresh-kb` diffs the last two lines to report Δ in the refresh report (see `kbas-refresh-kb` Step 4) — including `Δefficiency` / `Δdeflection_rate` when both rows have the fields.

## Config knobs (`agents.config.yaml.quality`, all optional, all defaulted)

| Key | Default | Meaning |
|---|---|---|
| `severity_weights.S1/S2/S3` | `9/3/1` | Gap severity weight in Risk Index |
| `size_normalization_loc` | `10000` | LoC per unit of "absorbed" risk |
| `risk_scale` | `4` | Calibration multiplier before clamping to 100 |
| `blocker_penalty` | `5` | Points subtracted per un-waived scorecard blocker |
| `risk_weight_in_health` | `0.5` | How much Risk Index drags down the combined Health Grade |
| `block_below_grade` | `null` (off) | If set (e.g. `"D"`), `kbas-refresh-kb` / project CI can fail when grade falls at/below this |
| `efficiency_token_baseline` | `50000` | Tokens per artifact hand-off treated as "expensive" for Efficiency Index `token_score` |
| `cost_estimate.blended_rate_per_1k_tokens_usd` | `0.006` | One $/1K-token rate used for every row unless overridden — Task Rollup `cost_usd` |
| `cost_estimate.model_pricing_overrides` | `{}` | Advanced, optional per-model rates; unlisted models fall back to the blended rate above |
| `effort_baseline.minutes_by_role` | kit default table (19 roles, worst-case-leaning) | Manual-effort minutes per role — Task Rollup / Executive block time-saved |
| `effort_baseline.default_minutes` | `90` | Fallback minutes for a role not in the table above |

## Hard rules

1. **Derived, not authored.** Nobody hand-edits `health.md` or `health-history.jsonl`. Fix the inputs (gaps, scorecards, usage-ledger), rerun `kbas-synthesize`/`kbas-refresh-kb`.
2. **Heuristic, labeled as such.** `health.md` always carries the "heuristic, not certification" banner.
3. **Append-only ledgers.** `scorecards.jsonl`, `usage-ledger.jsonl`, and `health-history.jsonl` are never rewritten, only appended (same discipline as `gaps.md` Closed section).
4. **No silent gating.** `block_below_grade` is opt-in and off by default; nothing fails a build because of this score unless the team turned that knob on. Efficiency Index never gates builds.
5. **Missing data degrades gracefully.** No scorecards yet → Quality Index is `N/A`, not `0`. No usage yet → Efficiency Index is `N/A`. No gaps yet → Risk Index is `0`, not `N/A`. No `session_id` rows → Task Rollup/Role ROI are omitted, not empty tables.
6. **Efficiency does not fold into Health Grade.** Reported alongside so pre-2.2.0 Health Grade trends stay comparable.
7. **Cost and time-saved are estimates, never audited figures.** Both have kit defaults (`cost_estimate`, `effort_baseline`) so they render with zero config, and must display rounded/banded (hard rule, not a footnote) everywhere they render (`health.md`, `value-report.md`, the Executive block).
8. **Aggregation over ledgers is exact arithmetic, not model-estimated.** Any sum/mean over more than ~20 rows MUST be computed via a deterministic tool (`jq`, `node -e`, etc.) by the rendering skill — never hand-summed in prose.

## Failure modes

| Failure | Detection | Recovery |
|---|---|---|
| `scorecards.jsonl` missing | `kbas-synthesize` Step 3.5 | Treat as zero entries; Quality Index `N/A`; create empty file |
| `usage-ledger.jsonl` missing | `kbas-synthesize` Step 3.5 | Treat as zero entries; Efficiency Index `N/A`; create empty file |
| `manifest.json` missing `lines` for a service | Step 3.5 | `size_factor = 1` for that service; warn |
| Malformed JSON line in any ledger | Step 3.5 / refresh | Skip the line, log `WARN: malformed ledger line <n>`, continue |
| `quality.*` config invalid (e.g., negative weight) | Step 3.5 | Fall back to documented defaults for that key; warn |

## See also

- `artifact-quality.md` — source of the 8-dim scorecard and the ledger-append step.
- `artifact-ids.md` — `G` counter and gap id stability that Risk Index depends on.
- `waivers.md` — waiver status feeds both indices.
- `scope-floor.md` — deflection source for Efficiency Index.
- `implement-stages.md` Stage 5 — usage-ledger append contract.
- `kbas-synthesize` — computes and renders `health.md` (Step 3.5).
- `kbas-refresh-kb` — diffs `health-history.jsonl` and surfaces Δ in the refresh report.
- `scripts/health-rollups.mjs` (kit repo) — reference deterministic implementation of Task Rollup / Role ROI arithmetic (LLD-0004 R-4). **`kbas-synthesize` Step 3.5 must invoke it** (`--usage` + `--agents`, `--json`); maintainer markdown via `--out-md`. Shared pure math in `scripts/health-rollups-core.mjs`; `quality.*` from `agents.config.yaml` via `scripts/minimal-yaml.mjs` + `quality-config.mjs`.
