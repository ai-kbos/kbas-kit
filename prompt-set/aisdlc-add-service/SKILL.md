---
name: aisdlc-add-service
description: Add a new service / package to an already-onboarded project — greenfield or brownfield. Updates agents.config.yaml.repos.list, physically scaffolds the repo/folder on disk if it doesn't exist yet (greenfield), scaffolds <kb>/services/<svc>/, runs targeted discovery (brownfield) or placeholder (greenfield), then re-synthesizes and refreshes generated skills.
author: Gautam V
version: 1.1.0
---

# Skill: aisdlc-add-service

**Persona:** **Gomzy the CTO > Service Onboarding**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files. Idempotent. Doesn't disturb other services. Works identically whether the new service already has code (brownfield) or doesn't exist on disk yet (greenfield).

## Purpose

Add a new service/package to an already-onboarded project — update config, scaffold on disk if needed, discover or placeholder it, then re-synthesize and refresh generated skills.

## Inputs

- `<workspace>/agents.config.yaml` (must exist).
- The new service path (provided by user).
- `agents.config.yaml.stack.*` (languages/runtimes/package managers — used only to suggest a minimal skeleton; never assumed without asking, see Step 3a).

## Outputs

- Updated `agents.config.yaml.repos.list` with the new entry.
- **Greenfield only, if the path doesn't exist on disk:** a physically scaffolded repo/folder at that path (see Step 3a) — not just KB documentation about a service that doesn't exist yet.
- `<kb>/services/<new-svc>/tech-spec.md` (discovered for brownfield, or placeholder for greenfield).
- `<kb>/services/<new-svc>/lld/.gitkeep`.
- Re-synthesized `<kb>/{ddd, ms-boundary, gaps, events, pipelines}.md` per arch matrix.
- Refreshed generated skill/rule files (only if `agents.config.yaml` content delta requires it) — via `aisdlc-refresh-skills`.
- New snapshot.

## Pipeline

### Step 1 — Ask

Ask the new-service questions (subset of full Question Bank):

- `name` (slug)
- `path` (absolute or repo-relative)
- `role` (service / library / frontend / infra)
- `bounded_context` (existing or new)
- `owns` (data + capabilities)
- `publishes` (HTTP API + events)
- `consumes` (HTTP from + events from)
- `data_stores`
- `language` / `runtime` / `package_manager`
- `owning_team`
- `kind` (greenfield / brownfield)

### Step 2 — Validate

- New service `name` does not collide with existing.
- `kind == brownfield` → `path` must exist and contain recognizable source (manifest file, at least one source file). Refuse otherwise — "brownfield" means code already exists.
- `kind == greenfield` → `path` may or may not exist yet. If it exists, it must be empty or contain only scaffolding-safe files (`.git/`, `README.md`, `.gitignore`) — refuse if it looks like it already has real code (that's brownfield, fix the `kind` answer).
- Bounded context: if new, surface for ADR review.

### Step 3 — Plan

```
PLAN
  agents.config.yaml.repos.list: append <new>
  <path>                                     (CREATE — greenfield + path missing only, see Step 3a)
  <kb>/services/<new>/tech-spec.md          (discover or placeholder)
  <kb>/services/<new>/lld/.gitkeep
  Re-synthesize: ddd.md, ms-boundary.md, gaps.md
  Refresh generated skills (if needed)
```

Show diff of `agents.config.yaml` change. Ask **Apply?**.

### Step 3a — Physical repo scaffold (greenfield only, path doesn't exist yet)

`aisdlc-add-service` documents services in the KB whether or not code exists yet — but a greenfield entry with **no folder on disk at all** leaves the team with a paper service and nowhere to actually write code. When `kind == greenfield` and `path` doesn't exist:

1. **ASK how to scaffold it** — never assume a stack-specific generator (this keeps the skill tech-agnostic):
   ```
   "<path>" doesn't exist yet. How should I create it?
     1. Empty folder + minimal manifest matching declared stack (language/runtime/package_manager from this answer)
     2. Empty folder + README + .gitignore only (no manifest — you'll scaffold the app yourself)
     3. Run a specific generator command you give me (e.g. "npm create vite@latest", "cargo new --bin", "django-admin startproject")
     4. Skip — just create the KB-side placeholder, I'll create the folder myself later
   ```
2. Per the answer:
   - **(1)** Create the directory; write the minimal manifest for the declared `language`/`runtime`/`package_manager` (e.g. `package.json` + `.gitignore` for Node, `pyproject.toml` for Python, `go.mod` for Go, `Cargo.toml` for Rust) — skeleton only, no framework opinion. Add a one-line `README.md` pointing at `<kb>/services/<new>/tech-spec.md` and `lld/` as the source of truth for what to build.
   - **(2)** Create the directory, `README.md`, `.gitignore` only.
   - **(3)** Run the exact command the user gave, in the parent directory of `path`, after showing it back and asking one more time before executing (running an external generator is a bigger side effect than writing a file — confirm explicitly).
   - **(4)** Skip entirely; proceed with the KB-side placeholder only, same as aisdlc 1.x behavior. Note in the summary that the physical repo still needs to be created before code can land.
3. If `repos.layout == polyrepo`: `git init` the new folder (branch `main`) unless the user already handled that in option (3).
4. If `repos.layout == monorepo`: add the new package to the monorepo manifest (`pnpm-workspace.yaml` / `turbo.json` / `nx.json` / `package.json` workspaces / `Cargo.toml` workspaces / `go.work` — whichever the workspace already uses) instead of a separate `git init`.
5. Never overwrite anything if the folder turns out to already have content when this step runs (re-check right before writing — race-safety).

### Step 4 — Apply (atomic)

1. Update `agents.config.yaml`.
2. If greenfield and Step 3a produced a scaffold plan → create the physical repo/folder per the confirmed option.
3. Create `<kb>/services/<new>/` with placeholder tech-spec OR run targeted discovery for that one repo (per `kind`).
4. Run `aisdlc-synthesize`.
5. Run `aisdlc-refresh-skills` if a re-render was triggered (new role needed, config delta affects generated prompts).
6. Update snapshot.

### Step 5 — Summary

```
aisdlc-add-service complete.
New service: <name> (<path>)
Kind: <greenfield | brownfield>
Repo scaffold: <created (option N) | skipped — create manually | already existed (brownfield)>
Tech-spec: <discovered N anti-patterns> | <placeholder>
Gaps delta: NEW=<n>
Skills refreshed: <yes/no>
Next: open <kb>/services/<new>/lld/ for the first feature LLD.
```

## Hard rules

1. **One service per invocation.** If user wants multiple, run multiple times.
2. **Don't disturb other services.** Synthesis pulls from existing tech-specs without re-discovering them.
3. **Ask, don't infer.** All required fields must come from the user — including HOW to scaffold a greenfield repo (never pick a framework/generator without asking, see Step 3a).
4. **Atomic.** Either everything applies or nothing does.
5. **Never scaffold over existing content.** Step 3a re-checks the target folder is still empty immediately before writing.

## Failure modes

| Failure | Detection | Recovery |
|---|---|---|
| Name collision | Step 2 | Refuse; ask user to rename |
| Path missing (brownfield) | Step 2 | Refuse — brownfield requires code to already exist; suggest `kind: greenfield` if that's actually the intent |
| Path already has real code (greenfield claimed) | Step 2 | Refuse; suggest `kind: brownfield` instead |
| Folder gained content between plan and apply (race) | Step 3a | Abort scaffold; re-run Step 2 validation; report |
| Generator command (option 3) fails or exits non-zero | Step 3a | Report the failure verbatim; do not proceed to KB-side steps until the folder is in a known state |
| New bounded context | Step 2 | Warn; advise user to open ADR before adoption proceeds |
| Discovery subagent fails | Step 4 | Roll back; report |

## Done-ness

- [ ] `agents.config.yaml.repos.list` updated.
- [ ] Greenfield + missing path: physical repo scaffold created (or explicitly skipped per user choice).
- [ ] `<kb>/services/<new>/` populated.
- [ ] Synthesis ran; aggregates updated.
- [ ] `aisdlc-refresh-skills` ran (if needed).
- [ ] Snapshot updated.
- [ ] Summary printed.
