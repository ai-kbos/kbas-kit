# Contributing to aisdlc

Thank you for contributing. This project is an open-source prompt-set and library for AI-driven SDLC onboarding.

## Branching model

Canonical: workspace `kbas-kit-kb/templates/engineering-standards.md` §1 and `.github/rulesets/branch-naming.json` (import per `.github/rulesets/README.md`).

| Prefix | Purpose |
|---|---|
| `main` / `master` | Protected default — PR + squash merge only |
| `feature/<ticket>-<kebab>` | Features |
| `fix/<ticket>-<kebab>` | Bug fixes |
| `chore/`, `docs/`, `ci/`, `refactor/`, `test/` | Tooling, docs, workflows, refactors, tests |
| `release/<version>`, `hotfix/<kebab>` | Release prep / emergency (ADR for review bypass) |

**Rules:** branch from `main`; no direct pushes to default branch; one concern per PR when possible.

## Git hooks (Husky)

After `npm install` in this repo, **Husky** installs automatically (`prepare` script). This is the only supported local git hook path — do not use `core.hooksPath` or pre-commit alongside it.

- **commit-msg** — conventional commits + `scripts/scope-floor-check.sh commit-msg` (blocks over-floor commits without `LLD-NNNN` / `ADR-NNNN`).
- **pre-push** — same scope-floor check vs `origin/main` + branch naming (aligned with `.github/rulesets/branch-naming.json`).

Over-floor work requires **`LLD-NNNN` or `ADR-NNNN` in commit message(s)** and in the **PR description** (CI `ci/scope-floor-link`). Label PR `trivial`/`hotfix` only when diff stays within 1 file / 25 LOC.

Dry-run: `npm run scope-floor`

## Pull request process

1. Open an issue for non-trivial changes (discuss scope first).
2. Fork / branch per table above.
3. Follow existing conventions in `lib/` and `prompt-set/`.
4. Update `ROLLOUT.md` §12 if you change user-visible behavior.
5. Bump `VERSION` (repo root) for releases; do **not** stamp release numbers in static playbooks/templates.
6. Before opening a PR that touches `lib/role-skills/*.tmpl`, run:

   ```bash
   node scripts/lint-templates.mjs
   ```

   Fails on: literal `_kbas-lib/` refs (must be `{{lib_path}}/`), duplicate playbook-list numbering, empty `{{ }}` placeholders.
7. Before opening a PR that touches `prompt-set/*/SKILL.md` or `lib/role-skills/*.md.tmpl`, run:

   ```bash
   ./scripts/lint-prompt-structure.sh
   ```

   Checks every meta-skill follows **ORBIT** and every role template follows **SPARK**, per `lib/playbooks/prompt-structure.md`. Fails on: missing required sections, renamed headers, acting roles missing `{{focus_ref}}`.
8. Open a PR with:
   - What changed and why
   - Test plan (how you verified)
   - Breaking-change note if applicable

## Release tags

Release version lives in repo-root [`VERSION`](VERSION). Changelog in [`ROLLOUT.md`](ROLLOUT.md) §12.

```bash
# After merging to default branch and confirming VERSION
./scripts/tag-releases.sh                 # create missing tags locally
./scripts/tag-releases.sh --fix-wrong     # move tags that don't match VERSION bumps
./scripts/tag-releases.sh --fix-wrong --push # push tags to GitHub
```

Historical tags `v1.0.0`–`v1.2.0` are retroactive markers on the initial commit (repo extracted from a monorepo). Current release tags `v$(cat VERSION)` on the release commit.

Consumers pin a release:

```bash
git clone https://github.com/ai-kbos/kbas-kit.git
cd kbas-kit
git checkout v$(cat VERSION)
./install.sh
```

### npm publish (maintainers)

1. Add GitHub repo secret **`NPM_TOKEN`**:
   - npmjs.com → **Access Tokens** → **Granular** or **Automation** (not a read-only token).
   - Permissions: **Publish** (and **Read**); org **`ai-kbos`**; scoped package **`@ai-kbos/kbas-kit`**.
   - Token user must be on team **kbos** ([team access](https://www.npmjs.com/settings/ai-kbos/teams/team/kbos/access)).
   - If publish returns **403**, rotate the token and update the secret; prefer [Trusted Publishers](https://docs.npmjs.com/trusted-publishers) (GitHub → `ai-kbos/kbas-kit`) to avoid long-lived tokens.
   - Re-run: `gh workflow run npm-publish -R ai-kbos/kbas-kit`
2. Merge release to `master`; ensure repo-root **`VERSION`** matches the tag you will ship.
3. `./scripts/tag-releases.sh --push` and `gh release create v$(cat VERSION) ...`.
4. Publishing **`release: published`** runs [`.github/workflows/npm-publish.yml`](.github/workflows/npm-publish.yml) — syncs `package.json` from `VERSION`, then `npm publish --provenance`.

**Test before publish** (CI runs the same on every PR):

```bash
npm run test:pack
# or: node scripts/sync-package-version.mjs && node scripts/npm-verify-pack.mjs
```

**Deprecate bad npm releases** (do not unpublish unless within npm policy window):

```bash
npm deprecate @ai-kbos/kbas-kit@3.1.3 "Broken tarball (no ROLLOUT.md). Use >=3.1.5."
npm deprecate @ai-kbos/kbas-kit@3.1.4 "Broken tarball (no ROLLOUT.md). Use >=3.1.5."
npm dist-tag add @ai-kbos/kbas-kit@3.1.5 latest   # after 3.1.5 is published
```

## What to change where

| Change type | Location |
|---|---|
| Onboarding questions | `lib/questions.yaml` |
| Project config schema | `lib/schema/agents.config.schema.json` |
| Meta-skill orchestration | `prompt-set/kbas-*/SKILL.md` |
| Role prompts (emitted to projects) | `lib/role-skills/*.md.tmpl` |
| Shared rules (single source) | `lib/playbooks/*.md` |
| KB / artifact templates | `lib/templates/*.md.tmpl` |
| Tool-specific emit rules | `lib/emitters/*.md` |
| Prompt shape (ORBIT/SPARK/FOCUS spec) | `lib/playbooks/prompt-structure.md` |

**SOLID principle for skills:** each meta-skill owns one pipeline step. Shared rules live in playbooks — do not duplicate across skills.
**Prompt structure:** every `SKILL.md` follows ORBIT, every role `.md.tmpl` follows SPARK — do not invent new section names; see `lib/playbooks/prompt-structure.md`.

## SemVer

Follow [`ROLLOUT.md`](ROLLOUT.md) §1. Breaking changes need a migration note in `lib/migrations/` and a major VERSION bump.

## Code of conduct

Be direct, respectful, and precise — same tone as the Gomzy persona: no fluff, cite evidence, ask when uncertain.

## Questions

Open a GitHub issue with the `question` label.
