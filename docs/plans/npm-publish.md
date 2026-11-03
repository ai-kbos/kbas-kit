# Plan: publish KBAS kit on npm

> Status: **implemented in repo** — first npm publish happens when `NPM_TOKEN` is set and a GitHub Release is published.

## Goals

- `npx kbas-kit@3.1.0` (or global `kbas`) installs meta-skills + `lib/` into the consumer’s machine the same way `./install.sh` does today.
- Version on npm **tracks repo-root `VERSION`** (single source of truth with Git tags `v$(cat VERSION)`).

## Package shape (proposed)

| Field | Value |
|--------|--------|
| `name` | `@ai-kbos/kbas-kit` (npm org [ai-kbos](https://www.npmjs.com/settings/ai-kbos), team **kbos**) |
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

- [ ] npm org/user (`gautam17`) + repository secret **`NPM_TOKEN`** (Automation token with publish).
- [x] `package.json`, `bin/kbas.cjs`, `.npmignore`, `.github/workflows/npm-publish.yml`, CI `npm pack` smoke.
- [ ] Reserve **`kbas-kit`** on npm (unscoped) before first publish — rename in `package.json` if taken.

## Non-goals (v1 npm)

- Publishing individual role skills as separate packages.
- Runtime dependency on npm for onboarded **projects** (only kit **install**).
