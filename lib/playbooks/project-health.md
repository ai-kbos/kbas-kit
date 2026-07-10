# Project health scoring (shared)

> Author: Gautam V
> Generic. Consumed by `aisdlc-synthesize` (compute + render) and `aisdlc-refresh-kb` (delta + trend). Read by `arch`, `scrum`, `reviewer`, and any role that needs a one-glance risk/quality signal.

## Why

`gaps.md` and per-artifact scorecards (`artifact-quality.md`) are rich but per-row / per-artifact. Nobody can answer "is this project getting better or worse?" from them at a glance. This playbook defines two indices — **Risk Index** and **Quality Index** — rolled into one **Health Grade**, computed from data that already exists, no new discovery required.

**Explicitly a heuristic, not a certification.** It exists to spot trend and direction, not to gate releases by default (see `agents.config.yaml.quality.block_below_grade`, off unless the team opts in).

## Inputs (all already produced by other skills)

| Source | What's read |
|---|---|
| `<kb>/gaps.md` | Open/closed/waived gap rows, severity, category (Architecture/Service-level/Frontend/Data/Infra-DevOps/Security/Compliance/**Agentic-AI**), `where` (blast radius) |
| `<kb>/.aisdlc/counters.json` | `G` count (sanity cross-check) |
| `agents.config.yaml.waivers[]` | Waived dimensions, expiry |
| `<kb>/.aisdlc/snapshots/<latest>/manifest.json` | Per-service `lines` (size normalization) |
| `<kb>/.aisdlc/scorecards.jsonl` | Append-only ledger of every artifact's 8-dim scorecard (see below) |
| `<kb>/.aisdlc/usage-ledger.jsonl` | Append-only per-invocation usage (tier, deflection, tokens) — feeds Efficiency Index |
| `agents.config.yaml.quality.*` | Optional weight/threshold overrides |

## The scorecard ledger (`<kb>/.aisdlc/scorecards.jsonl`)

`artifact-quality.md` §"Per-dimension scoring" already requires every role to print an inline scorecard at hand-off. This playbook adds one line: **also append it as JSON** so it becomes machine-readable history, not just a chat transcript. One line per artifact hand-off (append-only, never rewritten):

```json
{"ts":"2026-07-06T10:00:00Z","artifact_id":"LLD-0042","type":"LLD","service":"otc-order-service","dims":{"completeness":3,"correctness":2,"traceability":3,"testability":2,"nfr":1,"compliance":3,"operability":0,"reviewability":2},"blockers":["operability"]}
```

- `dims.<name>` = count of `✓` (0–3). A dimension scored `✗` is `0` **and** listed in `blockers`.
- `N/A — reason` dimensions are omitted from `dims` (not counted as 0, not counted as pass — excluded from the denominator for that artifact).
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

Computed from `scorecards.jsonl` entries within the **current snapshot window** (since the last `aisdlc-refresh-kb` snapshot; falls back to "all time" on first run):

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

### The usage ledger (`<kb>/.aisdlc/usage-ledger.jsonl`)

Append-only, one line per role hand-off **or** below-floor deflection (see `implement-stages.md` Stage 5 and `scope-floor.md`):

```json
{"ts":"2026-07-09T16:00:00Z","role":"bedev","tier":"T1","deflected_below_floor":false,"artifact_id":"LLD-0042","files_touched":3,"tokens_in":12000,"tokens_out":1800}
```

- `tier` ∈ `{T1, T2}` or omitted when `deflected_below_floor: true`.
- `tokens_in` / `tokens_out` may be `null` when the host tool does not expose them — never invent.
- Seeded empty by `aisdlc-generate` Phase 0 alongside `scorecards.jsonl`.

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

## Output: `<kb>/health.md`

Rendered by `aisdlc-synthesize` from `_aisdlc-lib/templates/health.md.tmpl` (KB-override resolvable like any other template). Contains: headline grade + Risk/Quality/Efficiency indices, per-service breakdown table, top risk contributors (gaps driving the score, by weight), quality dimension breakdown (which of the 8 dims is weakest), efficiency breakdown (deflection rate, T1 share, tokens/artifact), and a trend line once `aisdlc-refresh-kb` has run ≥ 2 times.

## Trend (`<kb>/.aisdlc/health-history.jsonl`)

Append-only, one line per `aisdlc-synthesize` or `aisdlc-refresh-kb` run:

```json
{"ts":"2026-07-06T10:00:00Z","risk_index":34,"quality_index":78,"efficiency_index":62,"health":61,"grade":"C","snapshot":"2026-07-06-1000","deflection_rate":18,"tokens_per_artifact":22000}
```

`aisdlc-refresh-kb` diffs the last two lines to report Δ in the refresh report (see `aisdlc-refresh-kb` Step 4) — including `Δefficiency` / `Δdeflection_rate` when both rows have the fields.

## Config knobs (`agents.config.yaml.quality`, all optional, all defaulted)

| Key | Default | Meaning |
|---|---|---|
| `severity_weights.S1/S2/S3` | `9/3/1` | Gap severity weight in Risk Index |
| `size_normalization_loc` | `10000` | LoC per unit of "absorbed" risk |
| `risk_scale` | `4` | Calibration multiplier before clamping to 100 |
| `blocker_penalty` | `5` | Points subtracted per un-waived scorecard blocker |
| `risk_weight_in_health` | `0.5` | How much Risk Index drags down the combined Health Grade |
| `block_below_grade` | `null` (off) | If set (e.g. `"D"`), `aisdlc-refresh-kb` / project CI can fail when grade falls at/below this |
| `efficiency_token_baseline` | `50000` | Tokens per artifact hand-off treated as "expensive" for Efficiency Index `token_score` |

## Hard rules

1. **Derived, not authored.** Nobody hand-edits `health.md` or `health-history.jsonl`. Fix the inputs (gaps, scorecards, usage-ledger), rerun `aisdlc-synthesize`/`aisdlc-refresh-kb`.
2. **Heuristic, labeled as such.** `health.md` always carries the "heuristic, not certification" banner.
3. **Append-only ledgers.** `scorecards.jsonl`, `usage-ledger.jsonl`, and `health-history.jsonl` are never rewritten, only appended (same discipline as `gaps.md` Closed section).
4. **No silent gating.** `block_below_grade` is opt-in and off by default; nothing fails a build because of this score unless the team turned that knob on. Efficiency Index never gates builds.
5. **Missing data degrades gracefully.** No scorecards yet → Quality Index is `N/A`, not `0`. No usage yet → Efficiency Index is `N/A`. No gaps yet → Risk Index is `0`, not `N/A`.
6. **Efficiency does not fold into Health Grade.** Reported alongside so pre-2.2.0 Health Grade trends stay comparable.

## Failure modes

| Failure | Detection | Recovery |
|---|---|---|
| `scorecards.jsonl` missing | `aisdlc-synthesize` Step 3.5 | Treat as zero entries; Quality Index `N/A`; create empty file |
| `usage-ledger.jsonl` missing | `aisdlc-synthesize` Step 3.5 | Treat as zero entries; Efficiency Index `N/A`; create empty file |
| `manifest.json` missing `lines` for a service | Step 3.5 | `size_factor = 1` for that service; warn |
| Malformed JSON line in any ledger | Step 3.5 / refresh | Skip the line, log `WARN: malformed ledger line <n>`, continue |
| `quality.*` config invalid (e.g., negative weight) | Step 3.5 | Fall back to documented defaults for that key; warn |

## See also

- `artifact-quality.md` — source of the 8-dim scorecard and the ledger-append step.
- `artifact-ids.md` — `G` counter and gap id stability that Risk Index depends on.
- `waivers.md` — waiver status feeds both indices.
- `scope-floor.md` — deflection source for Efficiency Index.
- `implement-stages.md` Stage 5 — usage-ledger append contract.
- `aisdlc-synthesize` — computes and renders `health.md` (Step 3.5).
- `aisdlc-refresh-kb` — diffs `health-history.jsonl` and surfaces Δ in the refresh report.
