# Upgrade — resolve kit root and KB path

> Used by `kbas-upgrade` and `aisdlc-guide` before version compare or migration. **Do not abort** only because the project workspace is not a kit clone.

## Resolve **installed kit root** (first hit wins)

Kit root = directory containing **`VERSION`**, **`lib/migrations/`**, **`lib/schema/agents.config.schema.json`**, and **`prompt-set/kbas-upgrade/`**.

| # | Source | How |
|---|--------|-----|
| 1 | Env | `$KBAS_KIT_ROOT` if it passes the kit-root check |
| 2 | User skills lib (Claude / Cursor) | `realpath ~/.claude/skills/_kbas-lib/..` (parent of `_kbas-lib` symlink) |
| 3 | User skills lib (Copilot) | `realpath ~/.copilot/skills/_kbas-lib/..` if the Claude symlink is missing |
| 4 | Legacy lib name | `realpath ~/.claude/skills/_aisdlc-lib/..` if `_kbas-lib` missing |
| 5 | npm global | `npm root -g` → `<root>/@ai-kbos/kbas-kit` (must contain `VERSION`) |
| 6 | Workspace vendored | `<workspace>/.kbas/lib/../..` only if `<workspace>/.kbas/lib/templates` exists **and** sibling `VERSION` under `.kbas/kit` if your project vendors kit there — else skip |
| 7 | Explicit ask | One line: "Set `KBAS_KIT_ROOT=/path/to/kbas-kit` or run `npm i -g @ai-kbos/kbas-kit && kbas install`" — **only after 1–6 fail** |

Read installed version: `cat <kit-root>/VERSION`.

Read changelog: **filesystem only** — `<kit-root>/ROLLOUT.md` §12. **Never** fetch ROLLOUT from GitHub, npm registry, or `repository.url` (404-prone; private repos; old tarballs).

If `ROLLOUT.md` is missing (npm kit before 3.1.5): do **not** abort. Summarize from `<kit-root>/lib/migrations/*.md` + `kbas-upgrade` Step 3 table; tell user to run `npm i -g @ai-kbos/kbas-kit@latest` for full changelog next time.

List migrations: `ls <kit-root>/lib/migrations/*.md`.

**Never** require the user to open the upgrade from inside the kit clone unless they are doing Step 0 kit-sync.

## Resolve **project pinned version** (legacy-safe)

1. If `agents.config.yaml` has **`kbas_version`** → use it.
2. Else if it has **`aisdlc_version`** (pre-3.0) → treat as pinned version; Step 4 must add `kbas_version` and remove `aisdlc_version` after confirm.
3. Else → ASK once; suggest reading last line of `<kb>/.kbas/upgrade-log.md` or `<kb>/.aisdlc/upgrade-log.md` if present.

## Resolve **KB path** (`<kb>`)

1. Read `project.kb_path` and `project.workspace_root` from `agents.config.yaml`.
2. Resolve path:
   - Absolute `kb_path` → use as-is if directory exists.
   - Relative `kb_path` → resolve against `project.workspace_root` if set, else workspace root (directory containing `agents.config.yaml`), else cwd.
3. If still missing, **search** (do not ask until search fails):
   - `<workspace_root>/<kb_path basename>`
   - Parent of workspace: `../<kb_path>`, `../*-kb`, `../*-KB`
   - Same directory as config: `<config_dir>/<kb_path>`
4. **Verify KB:** directory exists and any of: `templates/`, `services/`, `.kbas/`, `.aisdlc/`, `gaps.md`.
5. If multiple candidates → list paths; ask user to pick one.
6. If `kb_path` in config wrong but search found one → propose config fix in upgrade dry-run.

## Legacy KB metadata

- Prefer `<kb>/.kbas/`; if only `<kb>/.aisdlc/` exists, migration `2.5.0-to-3.0.0.md` applies on upgrade to 3.x.
- `usage-ledger.jsonl` under `.aisdlc/` is normal for 2.x — not a blocker.

## Migration inventory gaps (2.2.x → 3.x)

If pinned `< 2.5.0` and target ≥ `3.0.0`:

1. Apply **additive** defaults from `kbas-upgrade` Step 4 (2.3, 2.4, 2.5 bullets) — no separate script required for those minors.
2. Run **`lib/migrations/2.2.0-to-3.0.0.md`** (composite) **or** `2.5.0-to-3.0.0.md` when pinned ≥ `2.5.0`.
3. Do **not** abort because the project workspace only contains `2.1.0-to-2.2.0.md` — migrations live in **kit root**, not the project repo.
