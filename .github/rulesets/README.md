# GitHub Rulesets

Import order matters — apply all three before making the repo public.

```bash
# 1. Branch naming (must exist before contributors push)
gh api repos/ai-kbos/kbas-kit/rulesets --method POST --input .github/rulesets/branch-naming.json

# 2. Main branch protection
gh api repos/ai-kbos/kbas-kit/rulesets --method POST --input .github/rulesets/main-branch.json

# 3. Release tag protection (before first npm publish)
gh api repos/ai-kbos/kbas-kit/rulesets --method POST --input .github/rulesets/release-tags.json
```

## What each ruleset does

| File | Target | Key rules |
|---|---|---|
| `branch-naming.json` | All branches | Enforces `feature/`, `fix/`, `chore/`, `release/`, `hotfix/`, `docs/`, `ci/`, `refactor/`, `test/` naming. Blocks arbitrary names. |
| `main-branch.json` | `main`, `master` | No direct push · squash-only · 1 CODEOWNER review · conventional commit title · `ci/lint` + `ci/scope-floor-link` green |
| `release-tags.json` | `v*` tags | No deletion · no force-move · semver pattern enforced (`vMAJOR.MINOR.PATCH[-alpha\|beta\|rc.N]`) |

## Branch naming convention

Canonical (workspace layout): `../../kbas-kit-kb/templates/engineering-standards.md` §1 — branch table must stay in sync with `branch-naming.json` regex below.

Allowed prefixes enforced by `branch-naming.json`: `feature/`, `fix/`, `chore/`, `release/`, `hotfix/`, `docs/`, `ci/`, `refactor/`, `test/`, plus `main`, `master`, `develop`.

Direct commits to `main` are blocked. All changes go via PR with at least 1 CODEOWNER approval.
