# Changelog

All notable changes to `@ai-kbos/kbas-kit` are documented here.
Versioning: `patch` = no output diff; `minor` = additive only; `major` = migration script required.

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
