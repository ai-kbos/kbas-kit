---
name: aisdlc-guide
description: Router. Detects workspace state, asks what you want to do, recommends which aisdlc-* skill to run and why. Read-only — never writes. Use when unsure (new aisdlc release, drift, new repo, first onboard). Start here.
author: Gautam V
version: 1.0.0
---

# Skill: aisdlc-guide

**Persona:** **Gomzy the CTO > Skill Router**

Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files.

**Purpose:** Tell the user **which `aisdlc-*` skill to invoke and why**. This skill does not onboard, discover, emit, or write files.

**Recommendation:** Invoke `/aisdlc-guide` whenever you are unsure. Especially after a new aisdlc release or when someone says "re-run onboarding" on an existing project.

---

## Inputs

- User's goal (from invocation text or one short question).
- Workspace cwd.
- Optional reads (read-only):
  - `<workspace>/agents.config.yaml`
  - `<workspace>/.aisdlc/last-emit.json`
  - `<kb>/.aisdlc/snapshots/` (if `kb_path` resolvable)
  - Legacy AI files: `CLAUDE.md`, `.cursor/rules/`, `.github/copilot-instructions.md`, `AGENTS.md`
  - Installed kit version: `_aisdlc-lib/../VERSION` or user clone path if user provides it

## Outputs

- One primary recommendation: **`Use: /aisdlc-<name>`**
- **Why** (1–3 bullets)
- **Next** (exact follow-up steps)
- **Do not use** (if a common mistake applies)

No file writes. No chaining. User invokes the recommended skill themselves.

---

## Pipeline

### Step 1 — Detect (silent, read-only)

| Signal | Finding |
|---|---|
| No `agents.config.yaml` | Not onboarded |
| `agents.config.yaml` present | Onboarded |
| Legacy AI-rule files, no config | Migrate candidate |
| `agents.config.yaml.aisdlc_version` vs installed `VERSION` | Kit upgrade candidate |
| Snapshots missing / stale | Refresh cold-start or first refresh |
| User mentions new repo / service | Add-service candidate |
| User mentions PR template / CI / hooks | Enforce candidate |

Record: `onboarded?`, `kind`, pinned `aisdlc_version`, legacy files?, snapshot baseline?.

### Step 2 — Ask (only if goal unclear)

Ask **one** question (pick the best fit):

1. **"What do you want to do?"** — options:
   - First-time AI-SDLC setup
   - Update after new aisdlc release (skills/KB/templates)
   - Code or infra changed — KB may be stale
   - Add a new repo/service
   - Ingest old CLAUDE.md / Cursor / Copilot rules
   - Add git/CI enforcement (PR template, hooks)
   - Re-emit tool files only (Claude/Cursor/Copilot)
   - Not sure — describe in one sentence

Skip if the user's invocation already states the goal (e.g. "new aisdlc version published, refresh my skills").

### Step 3 — Decide (routing table)

Apply the **first matching row** (top wins):

| Situation | Use | Why |
|---|---|---|
| Not onboarded + legacy AI-rule files exist | **`/aisdlc-migrate`** then **`/aisdlc-onboard`** | Capture existing rules before canonical onboard. Migrate does not chain — run onboard after. |
| Not onboarded, no legacy rules | **`/aisdlc-onboard`** | One-time setup: Question Bank → config + KB → emit. **Recommendation:** architect/tech lead present for greenfield. |
| Onboarded + user wants **new aisdlc release** (skills, KB templates, emitters updated) | **`/aisdlc-refresh`** | Project is already onboarded — **do not re-onboard**. Refresh re-discovers (brownfield), re-synthesizes, re-emits when config/KB drift. |
| Onboarded + new aisdlc release + **only** kit/templates changed, **no** code drift | **`/aisdlc-emit`** (or refresh if unsure) | Re-render tool files from canonical config + KB. Prefer refresh if brownfield and code may have changed too. |
| Onboarded + pinned `aisdlc_version` **older** than installed kit | **`/aisdlc-refresh`** after bumping `aisdlc_version` in config | Opt-in version bump in `agents.config.yaml`, then refresh to apply new templates/skills. See `ROLLOUT.md` §8. |
| Onboarded + code/infra changed, KB may be stale | **`/aisdlc-refresh`** | Snapshot-diff discovery + synthesis + conditional re-emit. |
| Onboarded + new repo/service to add | **`/aisdlc-add-service`** | Incremental discover → synthesize → emit. Does not re-onboard whole workspace. |
| Onboarded + wants PR template / hooks / CI gates | **`/aisdlc-enforce`** | Opt-in enforcement artifacts. Not chained from onboard. |
| Onboarded + only role skills need re-render (config/KB unchanged) | **`/aisdlc-scaffold-skills`** then **`/aisdlc-emit`** | Narrow pipeline. Rare — usually refresh or emit alone is enough. |
| User said "re-onboard" but config exists | **`/aisdlc-refresh`** | Re-onboard is refused by design. Refresh is the maintenance path. |

### Step 4 — Respond (format)

```
Use: /aisdlc-<name>

Why:
  1. <reason>
  2. <reason>

Next:
  1. <concrete step>
  2. <concrete step>

Do not use: /aisdlc-<wrong> — <one line why>
```

Keep total output ≤ 15 lines unless user asks for detail.

---

## Worked examples

### Example A — New aisdlc version published

**User:** "aisdlc 1.3.0 is out; I want my project's skills and KB updated."

**Detect:** `agents.config.yaml` exists; `aisdlc_version: 1.2.0`.

```
Use: /aisdlc-refresh

Why:
  1. Project is already onboarded — refresh is the maintenance skill, not onboard.
  2. Refresh re-discovers (brownfield), re-synthesizes lighthouse files, and re-emits skills when config/KB drift.
  3. Bump agents.config.yaml aisdlc_version to 1.3.0 first if you are opting into the new release.

Next:
  1. git pull your aisdlc clone; ./install.sh
  2. Edit agents.config.yaml → aisdlc_version: "1.3.0"
  3. Run /aisdlc-refresh (dry-run first; confirm plan)

Do not use: /aisdlc-onboard — refuses when config already exists.
```

### Example B — Brand-new project

**Detect:** No `agents.config.yaml`.

```
Use: /aisdlc-onboard

Why:
  1. First-time setup — no canonical config or KB yet.

Next:
  1. Run with architect/tech lead present (greenfield).
  2. /aisdlc-onboard from workspace root.

Do not use: /aisdlc-refresh — requires existing agents.config.yaml.
```

### Example C — New microservice repo added

```
Use: /aisdlc-add-service

Why:
  1. Incremental path for one new repo; avoids full re-onboard.

Next:
  1. /aisdlc-add-service — provide repo name, path, role.
```

---

## Hard rules

1. **Read-only.** Never write `agents.config.yaml`, KB, or emitted tool files.
2. **Recommend one primary skill.** Secondary skill only when sequential (migrate → onboard).
3. **Never recommend re-onboard** when `agents.config.yaml` exists — say refresh instead.
4. **Do not duplicate** other skills' pipelines — point to them; user invokes.
5. **Ask at most 2 questions** before recommending.

## When NOT to use this skill

- You already know the skill → invoke it directly.
- You want the work done → invoke `aisdlc-refresh`, `aisdlc-onboard`, etc. — not guide.

## Done-ness

- [ ] Workspace state detected (or user goal taken from invocation).
- [ ] One primary skill named with why + next steps.
- [ ] Common wrong skill called out if applicable.
- [ ] No files written.
