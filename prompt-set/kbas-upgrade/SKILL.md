---
name: kbas-upgrade
description: Adopts a newer KBAS kit release into an already-onboarded project. Detects the version gap between the installed kit and the project's pinned kbas_version, runs any required lib/migrations/*.md script for major bumps, migrates agents.config.yaml to new schema fields/defaults, re-seeds new KB templates that didn't exist at last onboarding, bumps kbas_version, then chains kbas-refresh-kb + kbas-refresh-skills. Kit-clone workspaces without agents.config.yaml use Step 0 (kit-sync) instead. Dry-run by default.
author: Gautam V
version: 1.0.0
---

# Skill: kbas-upgrade

**Persona:** **Gomzy the CTO > Kit Upgrade**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files.

## Purpose

Answer one question — **"is my project's KBAS kit out of date, and if so, what changes when I adopt the new one?"** This is a **toolkit-version** operation, not a content-drift operation (`kbas-refresh-kb`) and not a legacy-rules import (`kbas-migrate`). Those three verbs are deliberately kept apart: `migrate` = bring outside AI-rule files in, `refresh` = bring the KB/skills back in sync with the project, `upgrade` = bring the *kit itself* forward a version.

**Recommendation:** Onboarded projects: run when your kit clone's `VERSION` is ahead of `agents.config.yaml` → `kbas_version`. Kit maintainers in the kit repo itself: Step 0 → `./scripts/kit-sync.sh`. `aisdlc-guide` routes both cases.

## Inputs

- **Kit clone OR onboarded project** — detected in Step 0.
- `<workspace>/agents.config.yaml` (required for Steps 1–8 only).
- **`lib/playbooks/upgrade-kit-resolution.md`** — resolve kit root + KB path + legacy `aisdlc_version` (required before Step 1).
- Installed kit `VERSION` from **kit root** (not assumed to be cwd).
- `ROLLOUT.md` at **kit root** (changelog between pinned and installed).
- `lib/migrations/<from>-to-<to>.md` (if present — required by policy for any major/breaking bump; may not exist for additive minor/patch bumps).
- `lib/schema/agents.config.schema.json` (current schema, to detect new fields/defaults missing from the project's config).
- `_kbas-lib/templates/*.md.tmpl` (to detect new KB templates that didn't exist at the project's last onboarding/upgrade).

## Outputs

- Updated `<workspace>/agents.config.yaml` → `kbas_version`.
- New default config blocks added where the schema gained optional fields (e.g. `quality.*` in 1.4.0) — additive only, never overwrites a field the project already set.
- New KB templates seeded into `<kb>/templates/` for anything that didn't exist at the project's last onboarding (e.g. `health.md.tmpl`, `engineering-standards.md.tmpl`) — via `kbas-generate`'s Phase 0 seeding logic, never overwriting an existing team-owned file.
- `<workspace>/.kbas/upgrade-log.md` — a permanent record of every upgrade run (from-version, to-version, what changed, what was applied).
- Chained: `kbas-refresh-kb` (optional, asked) then `kbas-refresh-skills` (to re-render prompts against the new kit templates).

## Pipeline

### Step 0 — Detect workspace kind

1. **Kit clone** — no `agents.config.yaml` at workspace root, but repo contains `VERSION`, `install.sh`, and `prompt-set/kbas-upgrade/` (or sibling meta-skills):
   - Explain: this is **kit sync**, not a project config upgrade.
   - Run `./scripts/kit-sync.sh` from kit root (or `DRY_RUN=1 ./install.sh` then lints if user wants dry-run only).
   - Print summary:
     ```
     kbas kit-sync complete.
     Kit version: {{VERSION}}
     Skills relinked: ~/.claude/skills/ and ~/.copilot/skills/
     Next: onboarded projects run /kbas-upgrade to bump kbas_version after pulling this kit.
     ```
   - **Stop.** Do not run Steps 1–8.
2. **Onboarded project** — `agents.config.yaml` exists → **Step 0.5** then Step 1.
3. **Neither** — not kit layout, no config → point to `/kbas-onboard` or `/aisdlc-guide`; stop.

### Step 0.5 — Resolve kit root, KB path, pinned version (onboarded projects only)

Execute **`_kbas-lib/playbooks/upgrade-kit-resolution.md`** before any version compare.

1. **Kit root** — `$KBAS_KIT_ROOT` → `~/.claude/skills/_kbas-lib/..` → `~/.copilot/skills/_kbas-lib/..` → `_aisdlc-lib/..` → npm `@ai-kbos/kbas-kit`; load `VERSION`, `ROLLOUT.md`, `lib/migrations/` from there. **Do not** require cwd to be the kit clone.
2. **KB path** — from `project.kb_path` + `project.workspace_root`; search sibling `*-kb` / parent dirs if missing; verify templates/services/`.kbas`/`.aisdlc`. Use resolved `<kb>` for all steps below.
3. **Pinned version** — `kbas_version` if set; else **`aisdlc_version`** (legacy 2.x) — same semver compare; plan rename to `kbas_version` in Step 4/6.
4. Print one line: `kit={{kit_root}} VERSION={{installed}} pinned={{pinned}} kb={{resolved_kb_path}}`.

If kit root cannot be resolved → stop with the playbook's npm/install hint, not a generic "provide kit clone" unless all resolution paths failed.

### Step 1 — Detect version gap

1. Read pinned version (Step 0.5) and installed kit `VERSION`.
2. If equal → report **"Already on {{version}}. Nothing to upgrade."** and stop (no-op, not an error).
3. If the installed kit is *older* than the pinned version → refuse with an explanation (the project is ahead of this kit clone — `git pull` the kit first).
4. Otherwise, classify the jump as **patch** / **minor** / **major** (major if crossing 3.0.0 or any migration-table boundary).

### Step 2 — Summarize what changed

If `<kit-root>/ROLLOUT.md` exists → print changelog rows between `pinned` and `installed` from §12.

If **missing** (broken npm tarball): **do not stop**; print migration scripts that apply (Step 3 table) + installed `VERSION`; recommend `npm i -g @ai-kbos/kbas-kit@latest`. **Never** download ROLLOUT from the network.

Group into:

- **Additive (safe to auto-apply):** new schema fields with sensible defaults, new optional KB templates, new playbooks.
- **Breaking (needs the migration script):** renamed skills, removed/renamed schema fields, changed file paths, changed slash-command names.

### Step 3 — Locate & run migration script(s) (breaking jumps only)

For every major boundary crossed, require a migration script under **`<kit-root>/lib/migrations/`** (never under the project repo alone):

| Pinned | Target | Script |
|--------|--------|--------|
| ≥ 2.5.0, < 3.0.0 | ≥ 3.0.0 | `2.5.0-to-3.0.0.md` |
| ≥ 2.2.0, < 2.5.0 | ≥ 3.0.0 | `2.2.0-to-3.0.0.md` (composite; includes additive 2.3–2.5 + 3.0 breaking) |
| ≥ 3.0.0 | higher | nearest `X.Y.Z-to-A.B.C.md` or none if patch/minor additive only |

1. **Missing** when required by table → **abort**; name the expected file under **kit root** and `KBAS_KIT_ROOT` used. Do **not** abort because the project tree only has old migration files.
2. **Present** → follow it verbatim: run its **Detection command**, its **Pre-migration checks**, then its **Migration steps** in order (each step here is its own dry-run + confirm, same as everywhere else in aisdlc), then its **Verification** section. If verification fails, follow its **Rollback** section and abort.
3. **Crossing 3.0.0:** after the migration script's rename steps, always run **`_kbas-lib/playbooks/legacy-aisdlc-cleanup.md`** (stale meta-skills, `_aisdlc-lib`, `.aisdlc/` dirs, stale emits). Use `scripts/legacy-aisdlc-cleanup.sh` when available. Do **not** treat rename-only as complete.

Patch/minor-only jumps skip this step entirely (additive changes don't require a migration script by policy).

### Step 4 — Migrate `agents.config.yaml` (additive fields only)

1. Diff the project's config against the current `lib/schema/agents.config.schema.json`.
2. For every schema field that's new since the pinned version and has a defined default → **add it with that default**, never touching a field the project already set.
   - **2.2.0 additive defaults (when upgrading from ≤2.1.0):** `conventions.scope_floor.enabled=true`, `max_files=1`, `max_loc=25`; `quality.efficiency_token_baseline=50000`. See `lib/migrations/2.1.0-to-2.2.0.md`.
   - **2.4.0 additive defaults (when upgrading from ≤2.3.0):** `conventions.destructive_ops_guardrail.enabled=true`; `conventions.live_verification.enabled=false`; `conventions.second_opinion.enabled=false` / `trigger_severity=S1`; `release.post_deploy_watch.enabled=false` / `window_minutes=30` / `error_rate_threshold_pct=5`. See `lib/migrations/2.3.0-to-2.4.0.md`.
   - **2.5.0 additive defaults (when upgrading from ≤2.4.0):** `conventions.pattern_learning.enabled=true` / `min_services_for_established=2`. Seed `<kb>/conventions.md` placeholder if missing (Phase-0-equivalent, additive-only). See `lib/migrations/2.4.0-to-2.5.0.md`.
   - **3.0.0 breaking (when upgrading from ≤2.5.0):** run `lib/migrations/2.5.0-to-3.0.0.md` — renames + **`legacy-aisdlc-cleanup.md`** + re-`install.sh` + `/kbas-refresh-skills`. See migration doc; do not skip for major jump.
   - **3.1.0 additive (when upgrading from ≤3.0.0):** no schema changes; see `lib/migrations/3.0.0-to-3.1.0.md` — run `/kbas-refresh-skills` after upgrade.
   - Also ensure `<kb>/.kbas/usage-ledger.jsonl` exists (create empty if missing) — same treatment as `scorecards.jsonl`.
3. For every schema field that's new and has **no** safe default (the schema requires a value) → **ASK**, don't guess.
4. Show the full config diff. Ask **"Apply?"**.

### Step 5 — Re-seed new KB templates

For every `_kbas-lib/templates/<name>.md.tmpl` that doesn't have a corresponding `<kb>/templates/<name>.*` file yet (i.e., it was added to the kit after this project's last onboarding/upgrade): seed it via `kbas-generate`'s Phase 0 logic (Category A verbatim with placeholders, Category B rendered once and resolved). **Never touch an existing KB template** — this is pure gap-filling, not a refresh of anything the team already owns.

### Step 5a — Seed `dashboard.html` if absent (LLD-0005, Category C)

If `<kb_path>/dashboard.html` doesn't exist yet (introduced to this project by this version
bump): render `_kbas-lib/templates/dashboard.html.tmpl` exactly once via `kbas-generate`'s
Phase 0 step 9 logic (`{{lib_scripts_relative}}` resolution, same rule). If it already exists,
**skip unconditionally** — same write-once contract as a fresh onboard; this step and
`kbas-generate` are the *only* two writers of this file, ever, and both honor skip-if-exists.

### Step 6 — Bump & log

1. Set `kbas_version: {{installed_version}}` in `agents.config.yaml`.
2. Append to `<workspace>/.kbas/upgrade-log.md`:
   ```markdown
   ## {{date}} — {{from_version}} → {{to_version}}
   - Classification: <patch|minor|major>
   - Migration script run: <path, or "none required">
   - Config fields added: <list, or none>
   - KB templates seeded: <list, or none>
   - dashboard.html seeded: <yes | already present>
   ```

### Step 7 — Chain refresh (asked, not automatic)

```
Kit upgraded to {{to_version}}.
Run /kbas-refresh-kb now to re-discover against any new pitfalls/playbooks? (recommended if it's been a while)
Run /kbas-refresh-skills now to re-render prompts against the new kit templates? (recommended — role-skill wording may have changed)
```

Chain whichever the user confirms. Do not force both — some upgrades (e.g. a pure schema-additive minor bump with no role-template changes) only need `kbas-refresh-skills`.

After refresh-skills completes (or is declined), suggest: **"Run `/kbas-cleanup` to verify no stale aisdlc legacy artifacts remain (AUD-011–014: old `generated by` headers, `.aisdlc/` dir, `aisdlc_version` key, legacy `aisdlc-*` skills)."**

### Step 8 — Summary

```
kbas-upgrade complete.
{{from_version}} → {{to_version}}  (<patch|minor|major>)
Config fields added: <N>
KB templates seeded: <N>
Migration script: <path | none required>
Refreshed: kb=<yes/no>, skills=<yes/no>
Upgrade log: <workspace>/.kbas/upgrade-log.md
```

## Hard rules

1. **Never skip a required migration script for a major boundary.** Missing script = abort, not improvise.
2. **Additive config changes only auto-apply with a default.** Anything requiring a real decision is ASKed.
3. **Never overwrite an existing KB file.** Re-seeding is strictly gap-filling for files that didn't exist before.
4. **Log every upgrade.** `upgrade-log.md` is append-only and permanent — it's the project's own changelog of "which aisdlc release am I actually running, and when did I move."
5. **Dry-run first; explicit confirm before any write**, same as every other aisdlc skill.
6. **Doesn't silently chain refresh.** Ask first — an upgrade and a refresh are still two different concerns even when run back to back.

## Failure modes

| Failure | Detection | Recovery |
|---|---|---|
| Kit clone invoked; user expected project upgrade | Step 0 | Completed kit-sync; explain `/kbas-upgrade` is for onboarded projects with `agents.config.yaml` |
| Project already on latest | Step 1 | Report no-op; stop |
| Project pinned version newer than installed kit | Step 1 | Refuse; tell user to update their kit clone |
| Required migration script missing at **kit root** | Step 3 | Abort; report path under `KBAS_KIT_ROOT/lib/migrations/` |
| Legacy `aisdlc_version` only | Step 0.5 | Treat as pinned; migrate to `kbas_version` during 3.0 step |
| KB path wrong / not found | Step 0.5 | Search playbook paths; propose config fix; ask only if ambiguous |
| Kit root not found (no npm/skills install) | Step 0.5 | Stop with `KBAS_KIT_ROOT` / `npm i -g @ai-kbos/kbas-kit && kbas install` |
| Migration script's verification step fails | Step 3 | Run its Rollback section; abort; report state |
| Schema field with no default and no way to infer it | Step 4 | ASK; never guess a security/compliance-relevant default |
| KB template re-seed collides with an existing file | Step 5 | Skip that one file; log it as "already present, not touched" |
| `dashboard.html` already exists | Step 5a | Skip unconditionally; log "already present" — not an error |

## Done-ness

- [ ] Step 0: workspace kind detected (kit-sync completed OR proceeding as onboarded project).
- [ ] Version gap detected and classified (patch/minor/major).
- [ ] Changelog summarized to the user.
- [ ] Migration script run (or confirmed unnecessary) for every major boundary crossed.
- [ ] Config additive fields applied (or ASKed where no default exists).
- [ ] New KB templates seeded without touching existing ones.
- [ ] `dashboard.html` seeded if absent (LLD-0005); untouched if already present.
- [ ] `kbas_version` bumped.
- [ ] `upgrade-log.md` appended.
- [ ] User asked about chaining `kbas-refresh-kb` / `kbas-refresh-skills`.
- [ ] Summary printed.
