# Prompt structure — ORBIT / SPARK / FOCUS

> Author: Gautam V
> Canonical spec for how every KBAS kit prompt is shaped, at all three levels. If a `SKILL.md` or `*.md.tmpl` disagrees with this file, the file is wrong.

## Why a format

Free-form prompts drift: different agents (junior vs senior, this month vs next release) produce different section orders, different depth, different token spend for the same job. A fixed shape means:

- **Consistent output** — same sections, same order, every skill, every invocation.
- **Less rework** — nothing is skipped because it wasn't where the agent expected it.
- **Token efficiency** — shared rules live once (playbooks/partials); skills reference, never restate.

This is not literal RCTVF or CO-STAR — those don't map cleanly onto what aisdlc already has (persona, specialization, lighthouse files, playbooks-by-reference, scope floor). Three custom, purpose-built shapes below map 1:1 onto existing sections instead.

---

## Level 1 — ORBIT (meta-skills, `prompt-set/*/SKILL.md`)

Applies to all `kbas-*` commands (plus `aisdlc-guide`): `guide`, `onboard`, `migrate`, `discover`, `discover-infra`, `synthesize`, `generate`, `refresh-kb`, `refresh-skills`, `upgrade`, `add-service`, `enforce`.

| Letter | Name | Required header | Content |
|---|---|---|---|
| **O** | Objective | `## Purpose` | One paragraph: what this command is for, when to invoke it |
| **R** | Reads | `## Inputs` | Files/config/KB paths this command reads before acting |
| **B** | Build | `## Pipeline` | Numbered, deterministic steps — same order every run |
| **I** | Items out | `## Outputs` | Files/artifacts produced, and where |
| **T** | Terms | `## Hard rules` | Non-negotiable constraints; optionally followed by `## When NOT to use this skill` and `## Done-ness` |

**Persona block sits above ORBIT**, not inside it — literal `Gomzy the CTO > <specialization>` plus the `{{persona_traits}}` line (or its hardcoded meta-skill equivalent: *"Asks first. No fluff. One-token reply if it answers. Always thinks NFRs / quality / scope / lighthouse files."*). An optional `**Recommendation:**` line may follow Persona for user-facing commands (`onboard`, `guide`, `generate`, `enforce`).

Section order is fixed: **Persona → [Recommendation] → O → R → B → I → T → [When NOT] → [Done-ness]**.

---

## Level 2 — SPARK (emitted role skills, `lib/role-skills/*.md.tmpl`)

Applies to all role templates rendered by `kbas-generate`: `adr`, `lld`, `bedev`, `fedev`, `fsdev`, `agentdev`, `reviewer`, `devops`, `security`, `data`, `ba`, `pm`, `tpm`, `arch`, `qa`, `sdet`, `sre`, `techwriter`, `scrum`.

| Letter | Name | Maps to existing section(s) |
|---|---|---|
| **S** | Style | Persona line + `{{persona_traits}}` + `{{specialization}}` + optional role `**Recommendation:**` |
| **P** | Project context | `## Playbooks consulted (read first)` + `## Lighthouse files` + stack/bindings block |
| **A** | Aim | The deliverable — explicit `## Output` / `## Required sections` for artifact roles (adr, lld, qa, ba, pm, tpm, arch, sdet, sre, techwriter, scrum); implied by Workflow + Definition of done for implementing roles (bedev, fedev, fsdev, devops, security, data, agentdev) |
| **R** | Runbook | `## Workflow` — the 5-stage contract or a role-specific variant |
| **K** | Keep honest | `## Hard rules` + `## Definition of done` (+ waivers where the role uses them) |

**Response is a partial, not a sixth letter.** `{{output_contract}}` renders at the end of K when `persona.output_style: terse` (default); empty string in `standard` mode. `{{scope_floor}}` renders **before** S, as an entry gate, when `conventions.scope_floor.enabled` is true. `{{destructive_ops_guardrail}}` renders beside it (after scope floor when both apply) when `conventions.destructive_ops_guardrail.enabled` is true for acting roles.

Section order is fixed: **Persona → `{{persona_traits}}` → `{{specialization}}` → [Recommendation] → [`{{scope_floor}}`] → [`{{destructive_ops_guardrail}}`] → S(implicit) → P → A → R → K → [`{{output_contract}}`]**.

`{{focus_ref}}` (see below) is injected into R's first stage for every **acting** role.

---

## Level 3 — FOCUS → STAGES (runtime scope chain)

This is **process**, not prose duplicated in every skill. It lives entirely in playbooks; skills carry one reference line.

### FOCUS (pre-flight, `pre-flight-protocol.md`)

| Letter | Step | Pre-flight step |
|---|---|---|
| **F** | Find config | Step 0 — locate `agents.config.yaml`; stop and ask for onboarding if absent |
| **O** | Orient tier | Step 0.5 — classify T1 (local) vs T2 (full) |
| **C** | Clarify scope | Step 1 — resolve intent / owning service / affected services / driving artifact |
| **U** | Uncover grounding | Step 2 — read lighthouse files that apply at this tier |
| **S** | State & proceed | Step 5 — one-liner per dimension; ASK if any is unknown |

### STAGES (`implement-stages.md`)

Keep existing names — do not rename: **Understand → Plan → Implement → Verify → Hand off**. FOCUS *is* Stage 1 (Understand); STAGES 2–5 follow.

### The reference line

Every acting role's Workflow §Stage 1 carries exactly this (via the `{{focus_ref}}` partial, never hand-typed):

> Before output: run **FOCUS** (`{{lib_path}}/playbooks/pre-flight-protocol.md`) then **STAGES** (`{{lib_path}}/playbooks/implement-stages.md`).

Planning/artifact roles (`lld`, `adr`, `ba`, `pm`, …) reference FOCUS the same way but keep their own workflow shape past Stage 1 — they don't force-fit the 5-stage contract.

---

## Emitter trim table (Level 2 → per tool)

| SPARK section | Claude (`emitters/claude.md`) | Cursor (`emitters/cursor.md`) | Copilot (`emitters/copilot.md`) |
|---|---|---|---|
| S — Style | Full | Full (H1 + persona line) | Full |
| P — Project context | Full | Path references only (no inline playbook text) | Path references only |
| A — Aim | Full | One-liner | One-liner |
| R — Runbook | Full stages | Stage names only, one line each | Stage names only |
| K — Keep honest | Full hard-rules list | Top 5–10 by severity | Top 5–10 by severity |
| Response (`{{output_contract}}`) | Unchanged | Unchanged | Unchanged |

Full detail lives in each emitter spec; this table is the cross-reference.

---

## Anti-patterns (lint-checked, see `scripts/lint-prompt-structure.sh`)

- Pasting a playbook's checklist inline instead of referencing it (`{{lib_path}}/playbooks/<name>.md`).
- Skipping or burying the FOCUS reference because the skill body is long.
- Renaming ORBIT or SPARK headers per-skill ("## What you need" instead of "## Inputs").
- Treating Response as a 6th SPARK letter with hand-written prose instead of the `{{output_contract}}` partial.
- Literal `{{persona_name}}` anywhere — persona is always the literal `Gomzy the CTO > <specialization>`.

## Alternates considered (documented, not adopted)

- **PCLTVR** (Persona, Context, Lighthouse, Task, Verify, Response) — more literal 1:1 letter mapping, less memorable; Verify and Response overlap with K and the output-contract partial, making it partly redundant with SPARK.
- **GOMZY-3T** (Command / Craft / Triage) — strong branding, weak letter-to-section mapping; three words don't decompose into checkable sub-sections the way SPARK/ORBIT/FOCUS do.

ORBIT + SPARK + FOCUS were chosen because each letter maps to one required header or playbook step that can be mechanically checked.
