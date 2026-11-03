# Reviewer — artifact & architecture hard blocks

> Author: Gautam V
> Kit-wide **Block** triggers beyond `engineering-standards.md` §5. The `reviewer` skill applies these in addition to project S1 rows from `gaps.md` and config-driven `{{reviewer_hard_blocks}}`.

## Architecture & data ownership

- Cross-context DB write (writing into another service's owned DB).
- Cross-context DB read where ADR forbids it.
- Schema migration drops column/table without dual-write rollout.
- New persistence engine or auth model change without ADR.

## Coverage & quality (without valid waiver)

- Test coverage on changed lines below project target **without** cited waiver `W-...`.
- Quality dimension (`artifact-quality.md`) shows `✗` **without** cited waiver.

## Waiver integrity

- Cited waiver id does not exist in `gaps.md` OR LLD §16.
- Cited waiver id is `EXPIRED` (revisit_date passed).
- Cited waiver dimension does not match the rule being skipped (waiver-laundering).
- S1 waiver attempted (S1 dimensions are non-waivable; require ADR).

## Artifact ids & supersession (`artifact-ids.md`)

- PR description references "the LLD" / "the ADR" without a numbered id (`LLD-NNNN` / `ADR-NNNN`).
- PR introduces a new artifact (LLD/ADR/PRD/etc.) without required frontmatter (`id`, `type`, `artifact_version`, `status`).
- Two non-superseded artifacts of the same type point at the same driver — silent duplicate.
- Major-revision artifact lacks `supersedes:` link, OR predecessor not flipped to `Status: Superseded` with `superseded_by` populated.
- `counters.json` not bumped (allocation skipped) — file id collides with existing artifact.
