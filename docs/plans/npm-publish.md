# Plan: publish KBAS kit on npm

> Status: **not implemented** — design for a future release (target after `v3.1.0` GitHub tag).

## Goals

- `npx kbas-kit@3.1.0` (or global `kbas`) installs meta-skills + `lib/` into the consumer’s machine the same way `./install.sh` does today.
- Version on npm **tracks repo-root `VERSION`** (single source of truth with Git tags `v$(cat VERSION)`).

## Package shape (proposed)

| Field | Value |
|--------|--------|
| `name` | `@gautam17/kbas-kit` or unscoped `kbas-kit` (check npm availability) |
| `version` | synced from `VERSION` in CI (no hand-edits in `package.json`) |
| `files` | `install.sh`, `lib/`, `prompt-set/`, `scripts/{kit-sync,check-repo-hygiene,lint-*,tag-releases}.sh`, `VERSION`, `LICENSE`, `README.md` |
| `bin` | `kbas` → thin Node or shell wrapper calling `install.sh --target-dir` |
| `engines` | `node >= 20` (wrapper only; kit stays bash-first) |

## Release pipeline

1. Maintainer merges release PR (`VERSION` + `ROLLOUT.md` §12).
2. `./scripts/tag-releases.sh --push` → GitHub tag `v3.1.0`.
3. `gh release create` (existing flow).
4. **New:** GitHub Action on `release: published`:
   - Read `VERSION`, set `package.json` version (or use `npm version from-git`).
   - `npm publish --access public` with `NPM_TOKEN`.
5. Post-publish: optional `npm dist-tag add kbas-kit@X.Y.Z latest`.

## Consumer UX

```bash
npx kbas-kit@latest          # runs postinstall → ~/.claude/skills + prompt-set
kbas upgrade                 # future: wrapper for kit-sync + pointer to /kbas-upgrade in project
```

Document parity with git install in `README.md` § Install (npm vs clone).

## Preconditions

- [ ] npm org/user (`gautam17`) + `NPM_TOKEN` in GitHub secrets.
- [ ] `package.json` + `.npmignore` (exclude `.git`, `docs/plans`, test fixtures).
- [ ] CI job idempotent test: pack tarball, assert `lib/playbooks/reviewer-artifact-gates.md` present.
- [ ] Decide scoped vs unscoped name; reserve on npm before announcement.

## Non-goals (v1 npm)

- Publishing individual role skills as separate packages.
- Runtime dependency on npm for onboarded **projects** (only kit **install**).
