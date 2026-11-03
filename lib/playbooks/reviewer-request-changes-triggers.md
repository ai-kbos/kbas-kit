# Reviewer — request-changes triggers (review-specific)

> Author: Gautam V
> **Request changes** when any item below applies. Lint/coverage/checklist/commit/branch failures come from `<kb>/templates/engineering-standards.md` §3–§6 — do not duplicate those rules here.

## LLD & scope

- LLD link missing or stale.
- Diff scope exceeds the LLD ("while I was here" refactors).

## Tests & mocks

- Missing tests for new branches.
- Mocking everything; no integration coverage.

## Performance & APIs

- N+1 queries in a hot path.
- Unbounded list endpoint (no pagination).
- New external call without timeout / retry / circuit-breaker.

## Observability & FE

- Logging request bodies that may contain PII.
- Frontend computing authoritative values (totals, permissions).
- Missing error path handling.
- Missing observability for new surfaces.
- Bundle size regression > 10% without justification.

## Data & dependencies

- Migration without `up` AND `down`.
- New dependency without justification.
- Floating versions on dependencies / IaC modules.

## Artifacts

- Artifact `artifact_version` not bumped on material edit.
- Singleton artifact (DoR/DoD, capability map) duplicated to a numbered file.

## Learned conventions

- Silent divergence from an **Established** row in `<kb>/conventions.md` with no justification in the PR description.
