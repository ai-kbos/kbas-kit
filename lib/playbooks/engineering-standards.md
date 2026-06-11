# Engineering standards — single source of truth

> Author: Gautam V

Every dev and reviewer skill **references this playbook** instead of re-listing rules. Project overrides live in `agents.config.yaml.conventions` and `<kb>/templates/pr-review-checklist.md`.

---

## 1. Branch naming

| Pattern | Use |
|---|---|
| `main` / `master` | protected default branch |
| `feature/<ticket>-<kebab>` | new work |
| `fix/<ticket>-<kebab>` | bug fixes |
| `chore/<kebab>` | tooling, deps, docs-only |
| `release/<version>` | release prep (optional) |

**Block:** direct commits to default branch (except hotfix policy documented in ADR).

## 2. Commit messages

Use [Conventional Commits](https://www.conventionalcommits.org/):

```
<type>(<scope>): <imperative summary>

[optional body]
[optional footer: Refs LLD-NNNN, ADR-NNNN]
```

Types: `feat`, `fix`, `docs`, `refactor`, `test`, `chore`, `ci`, `perf`, `build`.

**Block:** vague messages (`fix stuff`, `wip`, `updates`).

## 3. Lint and format gates

Before every PR:

1. Run project linter (`agents.config.yaml.conventions.lint_format`).
2. Run formatter; no manual style debates.
3. Fix all errors; warnings need waiver or fix.

**Block:** PR with lint errors. **Request changes:** new warnings without justification.

## 4. Test and coverage gates

- Changed lines: ≥ `agents.config.yaml.conventions.coverage_target` (default 80%).
- Critical paths: 100% coverage or cited waiver `W-...`.
- Tests must be deterministic (no time/network flake in unit tests).

**Block:** coverage below target without valid waiver.

## 5. Security — OWASP-aligned baseline

Applies to all code changes. Mapped to OWASP ASVS themes (not a full ASVS audit):

| Rule | ASVS theme | Verdict |
|---|---|---|
| Auth on every new endpoint | V4 Access Control | **Block** if missing |
| Authorization check per action | V4 | **Block** if missing |
| No secrets/tokens in code, config, logs | V6 Stored Cryptography / V7 Errors | **Block** |
| No PII/regulated data in logs | V7 | **Block** |
| Parameterized queries only | V5 Input Validation | **Block** on string interpolation |
| No shell exec with user input | V5 | **Block** |
| TLS verification enabled | V9 Communications | **Block** if disabled |
| No `Action:"*"` / `Resource:"*"` IAM | V1 Architecture | **Block** |
| Public endpoints rate-limited | V4 / V11 | **Block** if missing |
| Destructive ops need rollback plan | V1 | **Block** |
| Dependency CVEs: no known critical without waiver | V14 Dependencies | **Request changes** |

Full ASVS checklist for security reviews: cite sections in PR when relevant.

## 6. PR checklist contract

Every PR description MUST include:

1. **Links:** `LLD-NNNN`, `ADR-NNNN` (numbered — no "the LLD"), Jira/ticket id.
2. **Scope:** what changed; what was intentionally out of scope.
3. **Test evidence:** command run + result summary.
4. **Coverage:** % on changed lines (or waiver id).
5. **8-dim scorecard** from `artifact-quality.md` (every `✗` paired with `W-...`).
6. **Checklist:** copy from `<kb>/templates/pr-review-checklist.md`; mark each item.

Template lives at `<kb>/templates/pr-review-checklist.md` (seeded at onboard).

## 7. Reviewer enforcement

The `reviewer` skill applies this playbook plus project-specific hard blocks from `gaps.md`. Verdicts:

- **Block** — any §5 Block rule or project S1 gap.
- **Request changes** — §3–§4 failures, missing checklist items, scope creep.
- **Approve** — all gates pass; no open `request:` comments.

## 8. Waivers

Skip any gate only via `playbooks/waivers.md` ASK script + recorded `W-...` id. Never silent skip.

## 9. Optional repo enforcement

Prompt-side rules above apply in every AI-assisted flow. For git/CI blocking, run `/aisdlc-enforce` after onboard to emit PR template, hooks, and CI workflow from this playbook.
