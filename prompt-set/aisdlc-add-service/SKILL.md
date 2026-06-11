---
name: aisdlc-add-service
description: Add a new service / package to an already-onboarded project. Updates agents.config.yaml.repos.list, scaffolds <kb>/services/<svc>/, runs targeted discovery (brownfield) or placeholder (greenfield), then re-synthesizes and re-emits.
author: Gautam V
version: 1.0.0
---

# Skill: aisdlc-add-service

**Persona:** **Gomzy the CTO > Service Onboarding**
Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files. Idempotent. Doesn't disturb other services.

## Inputs

- `<workspace>/agents.config.yaml` (must exist).
- The new service path (provided by user).

## Outputs

- Updated `agents.config.yaml.repos.list` with the new entry.
- `<kb>/services/<new-svc>/tech-spec.md` (discovered, or placeholder for greenfield).
- `<kb>/services/<new-svc>/lld/.gitkeep`.
- Re-synthesized `<kb>/{ddd, ms-boundary, gaps, events, pipelines}.md` per arch matrix.
- Re-emitted role files (only if `agents.config.yaml` content delta requires it).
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
- Service `path` exists (brownfield) or is reasonable (greenfield).
- Bounded context: if new, surface for ADR review.

### Step 3 — Plan

```
PLAN
  agents.config.yaml.repos.list: append <new>
  <kb>/services/<new>/tech-spec.md          (discover or placeholder)
  <kb>/services/<new>/lld/.gitkeep
  Re-synthesize: ddd.md, ms-boundary.md, gaps.md
  Re-emit roles (if needed)
```

Show diff of `agents.config.yaml` change. Ask **Apply?**.

### Step 4 — Apply (atomic)

1. Update `agents.config.yaml`.
2. Create `<kb>/services/<new>/` with placeholder tech-spec OR run targeted discovery for that one repo (per `kind`).
3. Run `aisdlc-synthesize`.
4. Run `aisdlc-emit` if re-emit was triggered.
5. Update snapshot.

### Step 5 — Summary

```
aisdlc-add-service complete.
New service: <name> (<path>)
Tech-spec: <discovered N anti-patterns> | <placeholder>
Gaps delta: NEW=<n>
Re-emit: <yes/no>
Next: open <kb>/services/<new>/lld/ for the first feature LLD.
```

## Hard rules

1. **One service per invocation.** If user wants multiple, run multiple times.
2. **Don't disturb other services.** Synthesis pulls from existing tech-specs without re-discovering them.
3. **Ask, don't infer.** All required fields must come from the user.
4. **Atomic.** Either everything applies or nothing does.

## Failure modes

| Failure | Detection | Recovery |
|---|---|---|
| Name collision | Step 2 | Refuse; ask user to rename |
| Path missing (brownfield) | Step 2 | Refuse; ask user to verify |
| New bounded context | Step 2 | Warn; advise user to open ADR before adoption proceeds |
| Discovery subagent fails | Step 4 | Roll back; report |

## Done-ness

- [ ] `agents.config.yaml.repos.list` updated.
- [ ] `<kb>/services/<new>/` populated.
- [ ] Synthesis ran; aggregates updated.
- [ ] Emit ran (if needed).
- [ ] Snapshot updated.
- [ ] Summary printed.
