<!-- Branch naming & merge policy: see .github/rulesets/README.md -->

## Summary

<!-- 1–3 bullets -->

## Semver (required if you changed templates, schema, or pipeline defaults)

- [ ] **patch** — no output diff for existing configs
- [ ] **minor** — additive only; no migration
- [ ] **major** — migration in `lib/migrations/` linked
- [ ] N/A — not a public-surface change

_Classification:_

## KBAS scope floor

- [ ] Links **`LLD-NNNN` or `ADR-NNNN`** in this description (required if change exceeds scope_floor: 1 file / 25 LOC — see `agents.config.yaml` unless PR is labeled `trivial` or `hotfix` and within floor)
- [ ] Read `../kbas-kit-kb/templates/pr-review-checklist.md` (repo layout: KB is sibling of `kbas-kit/`)

## Checklist

- [ ] **`/lib-alignment`** verdict recorded (Align / Conditional) if public-surface change; N/A otherwise
- [ ] No new gap in `kbas-kit-kb/gaps.md` (or row added here)
- [ ] Tests / coverage gate per `kbas-kit-kb/templates/engineering-standards.md` when applicable
