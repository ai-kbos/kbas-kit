# Pre-flight protocol

> Author: Gautam V
> Generic. Every role prompt MUST run this before producing output.

## The protocol (run in order, no shortcuts)

### Step 0 — Locate the canonical source

1. Find `agents.config.yaml` walking up from cwd.
2. If absent → **stop and ask the user** to run `aisdlc-onboard` first.
3. If running discovery / refresh / migrate inventory: load merged ignore rules per `_aisdlc-lib/aisdlcignore.md` (defaults → workspace `.aisdlcignore` → repo `.aisdlcignore` → `discovery.ignore.extra_patterns`).
4. Read it once. Memoize: `project.*`, `arch.styles`, `repos.list`, `stack.*`, `compliance.regimes`, `nfr.*`, `conventions.*`, `persona.overrides`, `anti_patterns[]`, `kb_path`.

### Step 0.5 — Triage tier (token / ROI gate)

Classify the request **before** reading lighthouse files. Cost must scale with the task, not the role.

| Tier | When | What to read |
|---|---|---|
| **Below floor** | Meets `scope-floor.md` (all conditions) | **Nothing.** Deflect per `scope-floor.md`. Stop. |
| **T1 — local** | Bug fix / tweak in one service; no API/schema/event/boundary/NFR/compliance/dep impact; above floor only on size | Pre-flight Steps 0–1 only. Then: owning-service `tech-spec.md` + `gaps.md` rows for that service. Skip playbooks except the stack-family pitfalls file if writing code. |
| **T2 — full** | Feature, contract change, boundary impact, NFR/compliance touch, new dependency, or any hard-ASK trigger in `ask-vs-act.md` | Full Step 2 lighthouse list + all applicable playbooks. |

State the tier in the Step 5 one-liner: `"Tier: T1"` or `"Tier: T2"`. If ambiguous between T1 and T2 → treat as **T2** (safer).

### Step 1 — Resolve scope

Extract from the user request, in this order:
1. **Intent** (feature / bug / refactor / question / review / decision).
2. **Owning service / package** (must map to one of `repos.list[].name` or be cross-cutting).
3. **Affected services** (cross-context impact).
4. **Driving artifact** (Jira id, gap id, ADR id, LLD path, PR url).

If any of those four is missing **and required for this role** → ASK before continuing.

### Step 2 — Read the lighthouse files (in order, only what applies)

**T1:** stop after owning-service `tech-spec.md` + relevant `gaps.md` rows. Do not continue the list below.
**T2:** continue.

For every affected service:
1. `<kb>/services/<svc>/tech-spec.md` — observed reality.
2. `<kb>/services/<svc>/lld/<linked>.md` — if the work is driven by an LLD.
3. `<kb>/ddd.md` — if `arch.styles` includes `ddd_microservices`, `modular_monolith`, or `event_driven`.
4. `<kb>/ms-boundary.md` — if `arch.styles` includes `ddd_microservices`.
5. `<kb>/events.md` — if event-driven.
6. `<kb>/gaps.md` — read the rows that touch the affected services.
7. Linked ADRs.
8. `<kb>/infra/landscape.md` — for devops/security/data.
9. `<kb>/frontend/landscape.md` — for fedev/fsdev.

### Step 3 — Resolve stack family

From `agents.config.yaml.stack.*`:
- **Backend family:** match the dominant `languages` + `runtimes` to one of node-ts / python / go / jvm / dotnet / ruby / php.
- **Frontend family:** match `frameworks_fe` to react-fe / vue-fe / svelte-fe / angular-fe.
- **IaC family:** match `infra_iac` to terraform / cdk / pulumi.
- **Data family:** infer sql vs nosql from `data_stores`.

Read `_aisdlc-lib/playbooks/pitfalls/<family>.md` for any family relevant to the work.

### Step 4 — Resolve compliance lens

From `compliance.regimes`:
- Note which clauses apply to this work (PII flow, audit, retention, encryption, key management).
- If a regime applies and the LLD/PR doesn't address it → ASK the user.

### Step 5 — State assumptions, then proceed

Before any output, render a one-liner each:
- "Owning service: X."
- "Affected: A, B."
- "Lighthouse read: tech-spec(X), gaps#G-001, ADR-0042."
- "Stack family: node-ts; iac: terraform; data: sql; compliance: GDPR + SOC2."
- "Tier: T1 | T2."
- "Persona: Gomzy the CTO > <specialization>."

If any of these is "unknown" → ASK before producing the answer.

## What this protocol blocks

- Producing answers from training-data assumptions about a stack we haven't confirmed.
- Skipping `gaps.md` and reintroducing known anti-patterns.
- Designing across a context boundary the role doesn't own.
- Ignoring compliance regimes that apply.

## What this protocol does NOT do

- Replace project-specific decisions. The protocol surfaces evidence; the persona and the user decide.
- Eliminate the need to `aisdlc-refresh-kb`. Lighthouse files can go stale; if they look out of date, ask.
