# Changelog

All notable changes to `@ai-kbos/kbas-kit` are documented here.
Versioning: `patch` = no output diff; `minor` = additive only; `major` = migration script required.

---

## [3.3.0] — 2026-12-05

### Added

- **`lib/schema/agents.config.schema.json`** — `quality.cost_estimate` (ONE blended $/1K-token rate, kit default `0.006`, plus optional advanced per-model overrides — no team ever enumerates every model anyone might use) and `quality.effort_baseline` (kit-default minutes per role for all 19 roles, plus a `default_minutes` fallback). **Zero config required** — both work out of the box.
- **`usage-ledger.jsonl` / `scorecards.jsonl` row contracts** (`project-health.md`, `artifact-quality.md`) — optional `session_id`, `model` fields.
- **`project-health.md`** — Task Rollup (per `session_id`) and Role ROI (per role) formulas; business-language rounding rule (nearest $1, nearest 15 min — never fake-precise figures); aggregation-determinism hard rule (exact arithmetic via `jq`/`node -e` for >20 rows, rounding is display-only).
- **`artifact-quality.md`** — "Output layers" section: every role now prints an Engineer block (✓/✗ + token/time) and an Executive block (business language — "TIME SAVED: ~2h", "COST: ~$0" — zero jargon, zero ✓/✗, always rounded, labeled a rough estimate).
- **`lib/templates/health.md.tmpl`** — new Task Rollup / Role ROI sections, rendered only when `session_id` data exists (zero byte-diff on the common case).
- **`lib/templates/value-report.md.tmpl`** — new, on-demand, non-tech monthly export, business language. Not committed to `<kb>/`; no artifact id.
- **`lib/questions.yaml`** — optional "Value reporting" section, two questions: override the single blended rate and/or per-role minutes for roles with real data. Everything else keeps the kit default.
- **`scripts/health-rollups.mjs`** + `scripts/fixtures/health-rollups/` — deterministic reference implementation of the Task Rollup/Role ROI arithmetic, business-language rounding included, with `--self-test`.
- **`lib/migrations/3.2.0-to-3.3.0.md`**.

### Changed

- **`lib/playbooks/implement-stages.md`** — Stage 1 gains the `session_id` resolve-and-carry convention (reuse across a task chain; generate once if none exists; state it in the hand-off); Stage 5's usage-ledger JSON example gains `session_id`/`model`.
- **`lib/role-skills/reviewer.md.tmpl`** — carries `session_id` through to close the lld→dev→review task chain; appends scorecard + usage-ledger lines (previously had neither).
- **`roadmap.md`** — item 1.2 added (LLD-0004).

### LLDs implemented

- LLD-0004: Tiered quality/cost scorecard — Machine/Engineer/Executive layers.

### Known limitation (tracked, not fixed here)

- `gaps.md#G-011`: 10 of 19 generated role-skill templates (`devops`, `data`, `qa`, `sre`, `techwriter`, `arch`, `pm`, `tpm`, `scrum`, `security`) still have no usage-ledger append step at all — Task Rollup/Role ROI under-sample those roles. Degrades to thin data, never wrong data. Deferred to a follow-up LLD; retrofitting 10 templates is a distinct change surface from this release.

### Semver classification

**Minor** — all changes additive; zero output diff for a project with no `session_id` ledger data (the common case on upgrade day); no existing field removed or renamed. Migration doc at `lib/migrations/3.2.0-to-3.3.0.md`.

---

## [3.2.0] — 2026-11-13

### Added

- **`lib/playbooks/consumer-usage.md`** — canonical token-efficient AI-SDLC usage rules (10 sections: epic granularity, ask-don't-assume intake, approved-LLD-as-SSOT, dev invocation shape, model selection, no Plan Mode after Approve, reviewer scope, KB hygiene, KBAS routing, versioning policy). Single source of truth; all role skills reference it.
- **`lib/playbooks/lld-complexity-split.md`** — algorithm for AI to decide single LLD vs N standalone sibling LLDs (3 split signals: bounded context count, AC breadth, external integration owners).
- **`prompt-set/kbas-cleanup/SKILL.md`** — new `kbas-cleanup` meta-skill: KB audit with 14 checks (stale specs, orphaned/duplicate LLDs, oversized files, frontmatter compliance, LLD best-practice violations, post-upgrade legacy artifact detection). Dry-run by default; CONFIRM per action; archive never delete.
- **`lib/schema/agents.config.schema.json`** — `conventions.kb_staleness_days` field (integer, default 90) controlling kbas-cleanup AUD-001 staleness threshold.

### Changed

- **`lib/templates/lld.md.tmpl`** + **`kbas-kit-kb/templates/lld.md.tmpl`** — added §2.1 epic/story intake table, §2.2 ask-log, §2.3 decomposition note; preamble versioning policy note (Draft: no history; Post-Approved: in-place bump); provenance label `aisdlc` → `kbas`.
- **`lib/role-skills/lld.md.tmpl`** — pre-flight Q0/Q0.1 (epic story ids + per-story refs); Stage 1.5 complexity check; playbooks list adds consumer-usage + lld-complexity-split; versioning hard rules (16); SSOT-safe rule wording (no inline duplication of consumer-usage content).
- **`lib/role-skills/bedev.md.tmpl`**, **`fedev.md.tmpl`**, **`fsdev.md.tmpl`** — lighthouse #0 `consumer-usage.md` (invocation shape, no Plan Mode, model selection); LLD path pattern updated to `LLD-NNNN-*.md`.
- **`lib/role-skills/reviewer.md.tmpl`** — required invocation format `owner/repo@branch` + `LLD-NNNN`; LLD-as-SSOT reminder; diff ⊆ LLD scope validation note.
- **`lib/role-skills/security.md.tmpl`** + 13 other role templates — consumer-usage advisory line added under Hard rules.
- **`prompt-set/aisdlc-guide/SKILL.md`** — Purpose updated; `consumer-usage.md` reference added; routing table split into KBAS maintenance + dev workflow sections; `kbas-cleanup` row added.
- **`prompt-set/kbas-refresh-kb/SKILL.md`** — post-run advisory to consider `/kbas-cleanup` when ≥ 3 services changed.
- **`prompt-set/kbas-upgrade/SKILL.md`** — post-Step 7 advisory to run `/kbas-cleanup` to verify no legacy aisdlc artifacts.

### LLDs implemented

- LLD-0001: Token-efficient consumer guide and emitted skills
- LLD-0002: Epic-aware LLD skill — AI-driven complexity split, flat story references, ASK-log gate
- LLD-0003: KB audit skill (`kbas-cleanup`)

### Semver classification

**Minor** — all changes additive; no existing emit output diff for unchanged `agents.config.yaml`; no migration script required. Consumers run `./install.sh` after upgrade to get `kbas-cleanup`.

---

## [3.1.6] — 2026-11-06

Initial kbas-kit release tracked in this changelog.
