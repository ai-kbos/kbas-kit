# Project conventions — learned, not asserted

> Author: Gautam V
> Generic. Used by `kbas-synthesize` (render `conventions.md`) and `kbas-refresh-kb` (diff it). Consumed by every dev-facing role as a lighthouse file, alongside `<kb>/templates/engineering-standards.md`.

## Why this exists

`engineering-standards.md` is the team's **written, prescribed** rulebook — set once, edited deliberately. It says what *should* happen.

Every personalized role skill is grounded in *that* project's stack, gaps, and specialization — but nothing previously closed the loop on what the codebase **actually, repeatedly does** as it evolves. Two services can quietly diverge in naming, error shape, or doc style, and every subsequent skill invocation just inherits whichever service's tech-spec it happens to read. `conventions.md` is the mechanism that makes "consistent with what's needed on an ongoing basis" durable instead of re-derived per-invocation.

## Source data

Only already-structured, already-cited data — no new authoring burden, no invention:

- Every service's `tech-spec.md` §12 ("Conventions worth promoting") — populated by `kbas-discover`'s Step L, code **and** doc patterns.
- `<kb>/templates/engineering-standards.md` — for the Declared cross-check.

## Normalization & dedupe

1. For each §12 row across all tech-specs, normalize `(category, title)`: lowercase, strip punctuation, collapse whitespace.
2. Group rows with the same normalized `(category, title)`. `services` = the distinct set of services whose tech-spec listed it. `evidence` = union of cited paths (cap at 5; append `… (N more)` if truncated).
3. Categories are free text but should map to one of: `naming`, `structure`, `error-handling`, `logging`, `testing`, `commit`, `docs`, `other`. Discover should already be using concrete category-like phrasing; synthesize does not invent a category if the source row doesn't clearly imply one — falls back to `other`.

## Status assignment

| Status | Rule |
|---|---|
| **Declared** | The normalized title/category also appears (semantically) in `<kb>/templates/engineering-standards.md`. Takes priority over Established/Candidate — a declared rule is always surfaced in the cross-check table regardless of observed count. |
| **Established** | `len(services) >= conventions.pattern_learning.min_services_for_established` (default `2`), **or** `len(services) == total_services_in_repos.list` when the project has fewer services than the threshold (small projects shouldn't be stuck at Candidate forever). |
| **Candidate** | Everything else — observed in exactly one service (or below threshold on a multi-service project). |

## Rendering (`kbas-synthesize`, always after gaps.md/health.md)

1. Bucket every deduped row into `established` / `candidates` per the table above.
2. Build `declared_crosscheck`: for each rule in `engineering-standards.md` §3–§6 that has an observable code-shape equivalent, look up whether any tech-spec §12 row matches; `status` = `Confirmed by code` / `Not observed — declared only` / `Contradicted — see Drift`.
3. Split doc-pattern rows (category `docs`) into their own `doc_patterns` table using the same Established/Candidate rule.
4. `drift` table is populated only by `kbas-refresh-kb` (see below) — synthesize's first-ever render always has an empty Drift section.
5. Sort every table by `(status desc, category, title)` for byte-stable output — same idempotency contract as `gaps.md`.

## Drift detection (`kbas-refresh-kb`, Step 4)

On each refresh, after re-synthesizing `conventions.md.next`:

1. For every row that was **Established** in the current `conventions.md`, compare its `services` set to the same row in `.next`.
2. If the new `service_count` drops below the Established threshold → move it to a `drift` row: `was_count`, `now_count`, one-line note (e.g. "no longer observed in `order-service` — refactored in PR #, or discovery gap?").
3. Do **not** silently delete the row from Established — a human decides whether this is a regression (re-align the drifted service) or a legitimate pattern change (re-promote the new pattern, retire the old one). Surface only; never auto-resolve.
4. A row that moves from Candidate → Established between runs is a **PROMOTED** entry in the refresh report (informational, not drift).

## Consumption by role skills

- Every dev-facing role that already reads a service `tech-spec.md` also reads `<kb>/conventions.md` as a lighthouse file.
- When `conventions.pattern_learning.enabled != false`, dev roles get `{{conventions_lighthouse}}` at emit time (pointer to `<kb>/conventions.md`) — **not** an inlined duplicate of Established rows. Re-run `kbas-refresh-skills` after convention promotions.
- When pattern learning is **off**, `{{be_conventions}}` / `{{fe_conventions}}` / `{{agentic_conventions}}` fall back to capped tech-spec §12 text at emit time.
- `reviewer` treats an undocumented divergence from an Established row as a `request:` (not a hard `block:` — conventions are learned patterns, not compliance law; a justified deviation is fine, a silent one gets a comment).

## Hard rules

1. **Observation, not invention.** Every row traces to a real tech-spec §12 entry with evidence.
2. **Established requires repetition.** One service's habit is a Candidate, never Established, regardless of how good it looks — except the small-project exception above.
3. **Declared always wins the label**, even if observed count would otherwise say Candidate — a written team rule that's followed by only one service today is still "Declared", and the gap is the interesting signal (belongs in Drift/cross-check, not silently dropped).
4. **Drift is surfaced, never auto-resolved.** A human calls it regression or evolution.
5. **Stable sort.** Same inputs → byte-identical `conventions.md`.

## See also

- `<kb>/conventions.md` — the rendered artifact.
- `engineering-standards.md` (playbook) — the prescribed-rules counterpart.
- `kbas-discover` §L — where code/doc pattern evidence originates.
- `kbas-synthesize` — renders this file.
- `kbas-refresh-kb` — diffs it for drift/promotion.
