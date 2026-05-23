# `.aisdlcignore` — path exclusion for discovery & refresh

> aisdlc 1.0.0 · Author: Gautam V

Discovery, infra discovery, refresh hashing, and migrate inventory **must not** walk generated artifacts, dependencies, or paths the team marks out of scope. This file works like **`.gitignore`**: same syntax, same mental model.

## Locations (merge order)

Patterns are combined in this order; **later sources override earlier** for the same path (including `!` negation):

| Priority | Source | Path |
|---:|---|---|
| 1 | Built-in defaults | `_aisdlc-lib/defaults/aisdlcignore` (unless `discovery.ignore.use_builtin_defaults: false`) |
| 2 | Workspace | `<workspace_root>/.aisdlcignore` (or `discovery.ignore.workspace_file`) |
| 3 | Repo / package | `<repo_path>/.aisdlcignore` (or `discovery.ignore.repo_file`) |
| 4 | Inline | `discovery.ignore.extra_patterns[]` in `agents.config.yaml` |
| 5 | Per-repo inline | `repos.list[].ignore_extra[]` (optional) |

**Test path:** relative to the ignore file’s root — workspace file roots at `workspace_root`; repo file roots at that repo’s `path`.

## Syntax (gitignore-compatible)

- `#` — comment to end of line.
- Blank lines — ignored.
- `*` — matches anything except `/`.
- `**` — matches directories recursively (e.g. `**/node_modules/`).
- `?` — matches one character.
- `[abc]` — character class.
- Leading `/` — anchor to the ignore file’s root (`/dist/` = only `dist/` at root).
- Trailing `/` — directory only (`build/`).
- No leading `/` — match in any directory (`*.log` matches `foo/bar.log`).
- `!pattern` — negate; un-ignore a path ignored by an earlier pattern (last match wins).
- `\` — escape `*`, `?`, `[`, leading `#` or `!`.

**Not supported in 1.0.0:** git’s optional `**/` middle-anchor-only rules beyond standard glob; treat like git 2.x default behavior.

## What must be ignored when matched

- Directory walks (tree, LoC estimates, file search).
- Anti-pattern scans (no cites from ignored paths).
- Refresh **source-tree hash** (ignored paths do not affect “repo changed” detection).
- Migrate inventory (optional: still list ignored paths in report as “skipped by .aisdlcignore”).

**Still allowed:** reading an ignored path if the user **explicitly** opens it or names it in chat — the ignore applies to **automated** discovery only.

## Agent algorithm (deterministic)

For candidate path `P` (POSIX, relative to repo root):

1. Normalize: no leading `./`, collapse `//`.
2. Load merged pattern list (order above).
3. For each pattern, convert to a match test (glob → regex or use git check-ignore semantics).
4. **Last matching line wins** (including `!`).
5. If final state is “ignored” → skip `P`; else include `P`.

When unsure, prefer **ignore** for obvious dependency dirs; prefer **include** for `src/`, `lib/`, `terraform/`, `.github/workflows/`.

## Canonical files

| File | Created by |
|---|---|
| `<workspace>/.aisdlcignore` | `aisdlc-onboard` (from template + user edits) |
| `<repo>/.aisdlcignore` | optional; team adds per service |
| `_aisdlc-lib/defaults/aisdlcignore` | shipped with aisdlc |

## `agents.config.yaml` block

```yaml
discovery:
  ignore:
    use_builtin_defaults: true
    workspace_file: .aisdlcignore
    repo_file: .aisdlcignore
    extra_patterns:
      - "otc-kb/.aisdlc/snapshots/**"
```

## Reporting

Discovery subagent MUST add to tech-spec §1 (Snapshot) or a footnote:

```
Ignored paths: .aisdlcignore (workspace + repo), N patterns, ~M paths skipped.
```

If an entire repo is only generated code and should be skipped, use a repo-level `.aisdlcignore` with `*` and `!src/` rather than removing the repo from `repos.list`.
