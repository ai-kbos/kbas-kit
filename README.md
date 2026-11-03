# KBAS — Knowledge-base Agent Skills

Open kit for **AI-SDLC**: reusable onboarding for any team or project — greenfield or brownfield, single repo or polyrepo, any arch style.

**KBAS** is the product name (`/kbas-onboard`, …). **AI-SDLC** / **aisdlc** is the methodology (ask-first, lighthouse files). Entry router: **`/aisdlc-guide`**.
Produces a canonical `agents.config.yaml` + a `<project>-kb/` knowledge base, then **emits** the same content as
**Claude Code skills**, **Cursor rules + commands**, and **GitHub Copilot instructions + prompts** so any team member,
on any of those tools, gets the same Gomzy.

> Persona literal everywhere: **`Gomzy the CTO > <specialization>`** — never assumes, no fluff, asks first,
> one-token reply if it answers, always thinks NFRs / quality / scope / lighthouse files
> (ADRs, DDD, MS boundary, tech specs). The persona name is **not** a variable; only the specialization slot varies per prompt.

---

## What this gives a project

A deterministic pipeline:

```
kbas-onboard
  ├─ asks the fixed Question Bank (lib/questions.yaml)
  ├─ writes <workspace>/agents.config.yaml      ← canonical source
  └─ (greenfield + path missing) physically scaffolds the new repo too, not just KB docs

kbas-discover           (brownfield only — deep, parallel per-repo)
  └─ <project>-kb/services/<svc>/tech-spec.md

kbas-discover-infra
  └─ <project>-kb/infra/landscape.md

kbas-synthesize
  ├─ <project>-kb/ddd.md             (only if arch style ∈ ddd/modular/event)
  ├─ <project>-kb/ms-boundary.md     (only if microservices)
  ├─ <project>-kb/gaps.md            (always for brownfield)
  ├─ <project>-kb/health.md          (always — risk/quality score, see below)
  └─ <project>-kb/conventions.md     (always — learned code/doc patterns, see below)

kbas-generate            ← one skill, every render (was 3: scaffold-kb + scaffold-skills + emit)
  ├─ <project>-kb/                        (Phase 0 — only if it doesn't exist yet)
  ├─ <workspace>/.claude/skills/<role>/SKILL.md    (Phase 1+ — Claude is one target among equals now)
  ├─ <workspace>/.cursor/rules/*.mdc + .cursor/commands/<role>.md
  └─ <workspace>/.github/copilot-instructions.md + .github/prompts/<role>.prompt.md
```

Maintenance — four verbs, four distinct jobs, deliberately kept apart:

```
aisdlc-guide           — not sure which skill? detects state, recommends skill + why (read-only)
kbas-migrate         — bring OUTSIDE AI-rule files IN (once, pre-onboard): CLAUDE.md / .cursor/rules / copilot-instructions
kbas-upgrade         — bring the KIT ITSELF forward a version: migration script, config schema, new KB templates, kbas_version bump
kbas-refresh-kb      — bring the KB back in sync with the CODE: re-discover + diff against last snapshot, propose ADRs
kbas-refresh-skills  — bring generated PROMPTS back in sync with config/KB/kit: checks staleness, delegates to kbas-generate
kbas-add-service     — onboard a new repo into existing workspace (physically scaffolds it too, if greenfield and missing)
kbas-enforce         — optional: PR template, hooks, CI gates (after onboard)
```

Every skill has the persona pre-applied: **dry-run by default**, **explicit confirm before any destructive write**.

---

## Layout

```
kbas-kit/
├── README.md                  # this file
├── install.sh                 # symlinks prompt-set/* into ~/.claude/skills/
├── persona.md                 # Gomzy — single source of persona text
├── prompt-set/                # user-level META prompts (Claude Code SKILL.md format)
│   ├── aisdlc-guide/
│   ├── kbas-onboard/
│   ├── kbas-migrate/
│   ├── kbas-discover/
│   ├── kbas-discover-infra/
│   ├── kbas-synthesize/
│   ├── kbas-generate/          # replaces 1.x's scaffold-kb + scaffold-skills + emit
│   ├── kbas-refresh-kb/        # replaces half of 1.x's aisdlc-refresh
│   ├── kbas-refresh-skills/    # replaces the other half
│   ├── kbas-upgrade/           # new — kit-version adoption (was silently folded into refresh)
│   ├── kbas-add-service/
│   └── kbas-enforce/
├── lib/
│   ├── questions.yaml                       # fixed onboarding question bank
│   ├── kbasignore.md                      # .kbasignore syntax + merge order
│   ├── defaults/kbasignore                  # built-in excludes (deps, build, .git, …)
│   ├── arch-styles.md                       # per-arch emit matrix
│   ├── schema/agents.config.schema.json     # JSON-schema for canonical source
│   ├── templates/                           # KB content templates ({{ placeholders }})
│   │   ├── kb-readme.md.tmpl
│   │   ├── claude-md.tmpl                   # workspace CLAUDE.md
│   │   ├── tech-spec.md.tmpl
│   │   ├── ddd.md.tmpl
│   │   ├── ms-boundary.md.tmpl
│   │   ├── agent-boundary.md.tmpl            # role-driven (agentdev), not arch-style-driven
│   │   ├── gaps.md.tmpl
│   │   ├── health.md.tmpl
│   │   ├── conventions.md.tmpl
│   │   ├── infra-landscape.md.tmpl
│   │   ├── adr.md.tmpl
│   │   ├── lld.md.tmpl
│   │   ├── pr-review-checklist.md.tmpl
│   │   ├── engineering-standards.md.tmpl    # team's coding standards (KB-owned after scaffold)
│   │   └── kbasignore.tmpl                # workspace .kbasignore template
│   ├── role-skills/                         # ROLE prompt templates (rendered into workspaces)
│   │   ├── adr.md.tmpl
│   │   ├── lld.md.tmpl
│   │   ├── bedev.md.tmpl
│   │   ├── fedev.md.tmpl
│   │   ├── fsdev.md.tmpl
│   │   ├── agentdev.md.tmpl                 # opt-in; agentic-AI/LLM systems, framework-agnostic
│   │   ├── reviewer.md.tmpl
│   │   ├── devops.md.tmpl
│   │   ├── security.md.tmpl
│   │   └── data.md.tmpl
│   └── emitters/                            # how to render the canonical source per tool
│       ├── claude.md
│       ├── cursor.md
│       └── copilot.md
└── examples/
    └── billing.agents.config.yaml           # compliance-neutral reference instance
```

---

## Install (per machine)

**Git (pin a release tag):**

```bash
git clone https://github.com/Gautam17/kbas-kit.git
cd kbas-kit
git checkout v$(cat VERSION)    # pin to a release tag
./install.sh                    # symlinks prompt-set/* → ~/.claude/skills/
                                # symlinks lib/         → ~/.claude/skills/_kbas-lib/
./scripts/kit-sync.sh           # kit maintainers: after git pull
```

**npm (same symlinks via `install.sh`; requires bash):**

```bash
npm install -g kbas-kit@3.1.0   # or: npx kbas-kit@3.1.0 install
kbas install                    # re-run after upgrade
```

Skip auto-install on `npm install` in a project dependency tree: `KBAS_SKIP_POSTINSTALL=1`.

Then in any project workspace — **with your architect or tech lead present** for greenfield:

```
> /aisdlc-guide      # not sure? detects state → recommends skill + why
> /kbas-onboard    # first-time setup
```

Onboarding defaults to **one AI tool** (detected from your workspace). Add more only if your team genuinely uses multiple.

Optional after onboard:

```
> /kbas-enforce    # PR template, hooks, CI gates
```

Each workspace gets a **`.kbasignore`** at the root (gitignore syntax). Discovery, infra discovery, and refresh hashes skip matched paths. Built-in defaults always apply unless disabled in `agents.config.yaml` → `discovery.ignore`. See `lib/kbasignore.md`.

(or invoke the skill via Cursor/Copilot once `kbas-generate` has run there.)

---

## Determinism guarantees (why this stops drift)

| Risk | Mitigation |
|---|---|
| Free-form questions → divergent output | Pinned `lib/questions.yaml`, same order, same wording |
| Free-form discovery prompt | Pinned subagent prompt in `kbas-discover/SKILL.md` |
| Template drift | Templates live in `lib/templates/`; meta-skills must read, fill, emit — never improvise |
| Stale state | `kbas-refresh-kb` snapshots tech-specs and shows a diff |
| Tool divergence | Single canonical source (`agents.config.yaml` + `<project>-kb/*.md`); tool-specific files are emitted, never hand-edited |

---

## Hard rules (Gomzy)

1. **Ask, don't assume.** Every meta-skill runs the question flow first.
2. **Dry-run by default.** Show the file plan, ask to confirm, then write.
3. **One canonical source.** If a fact lives in two places, the emitter is wrong.
4. **Lighthouse files first.** Skills always read `agents.config.yaml`, the KB's `ddd.md` (if present), `ms-boundary.md` (if present), `gaps.md` (if present), and the relevant `tech-spec.md` before doing anything.
5. **Refresh, don't re-onboard.** If code changed, run `kbas-refresh-kb`. If generated prompts look stale, run `kbas-refresh-skills`. If the kit itself is a newer version, run `kbas-upgrade`.

---

## What you decide vs what aisdlc enforces

### You decide (during `/kbas-onboard`)

These are **project choices** — aisdlc asks, you (ideally your architect / tech lead) answer:

| Area | Examples |
|---|---|
| **Project** | Name, greenfield/brownfield, domain, workspace layout, KB location |
| **Architecture** | Styles (DDD, microservices, monolith, event-driven, …), principles |
| **Repos** | Single/poly/monorepo, service list, visibility |
| **Stack** | Languages, runtimes, frameworks, data stores, IaC, CI/CD |
| **NFRs & compliance** | Availability, latency, RTO/RPO, regimes (SOC2, HIPAA, …) |
| **Tooling** | Primary AI tool (Claude / Cursor / Copilot / …); extra tools only if needed |
| **Roles** | Which expert skills to emit (`bedev`, `qa`, `reviewer`, `arch`, …) |
| **Conventions** | Coverage target, review strictness, branch model, lint/format stack |
| **Persona addenda** | `persona.overrides` — domain glossary, hard-rule extensions (additive only) |

aisdlc **never** decides these for you. It captures your answers in `agents.config.yaml` and the KB.

### aisdlc enforces (every run, every skill)

These are **system guarantees** — same for junior and senior, same every invocation:

| Benefit | How |
|---|---|
| **Gomzy persona** | `Gomzy the CTO > <role>` — expert CTO tone: ask don't assume, no fluff, short and sharp |
| **Consistent core traits** | `_persona-traits.md` injected into every meta-skill and emitted role skill |
| **Project-specific expertise** | `_specialization.md` (`{{specialization}}`) makes every emitted role the ideal expert for THIS project's domain/stack/quality bar/compliance — grounded in existing lighthouse files, not a generic role |
| **Consistent output shape** | `{{output_contract}}` — numbered lists, min tokens, inline id citations, one-word verdicts |
| **Abstracted prompt engineering** | Shared rules in `lib/playbooks/` — skills reference, never duplicate |
| **Less rework** | Pre-flight + LLD-required + confirm-before-write + waivers (no silent skips) |
| **Lighthouse-first** | Always read `agents.config.yaml`, DDD, gaps, tech-specs, ADRs before acting |
| **Deterministic onboarding** | Fixed Question Bank — same questions, same order, every project |
| **Single canonical source** | One config + KB; tool files are emitted, not hand-edited |
| **Quality gates, team-owned** | `<kb>/templates/engineering-standards.md` — OWASP, lint, branch/commit, PR checklist; edited in your KB, not the kit |
| **Artifact discipline** | Numbered ids (`LLD-NNNN`), supersession, duplicate detection |
| **8-dim quality rubric** | `artifact-quality.md` — same scorecard on every artifact |
| **Project health score** | `health.md` — Risk Index + Quality Index + Health Grade + **Efficiency Index** (token ROI / deflection) from `gaps.md` + scorecards + usage-ledger; trended by `kbas-refresh-kb` |
| **Scope floor** | Implementing skills self-deflect below `conventions.scope_floor` (small bugs stay manual — token budget + developer control). See `playbooks/scope-floor.md` |
| **Destructive-ops guardrail** | Acting skills require `CONFIRM <resource> in <env>` before blast-radius commands (`playbooks/destructive-ops-guardrail.md`; on by default) |
| **Tiered pre-flight** | T1 local vs T2 full — lighthouse/playbook reads scale with task size, not role |
| **Dry-run by default** | File plan + explicit confirm before destructive writes |
| **Stack-aware pitfalls** | Family-specific anti-patterns from your actual stack |
| **Personalized expert skills** | Emitted skills embed *your* stack, gaps, conventions — not generic prompts |
| **Learned project conventions** | `conventions.md` — project-wide code/doc patterns mined from every service's tech-spec, promoted Candidate → Established once observed consistently, re-diffed by `kbas-refresh-kb`; keeps skills consistent as the codebase evolves, not just personalized at onboarding (`playbooks/project-conventions.md`) |
| **Optional git/CI enforcement** | `/kbas-enforce` — PR template, hooks, CI; optional scope-floor-link + post-deploy-watch gates |
| **Opt-in live verification** | QA may run a configured browser/API tool against non-prod; findings fold into `TP-NNNN` (`playbooks/live-verification.md`) |
| **Opt-in second opinion** | Reviewer may cross-check hard-blocks only (`playbooks/second-opinion.md`) |
| **Decisions index** | Deterministic `<kb>/.kbas/decisions-index.json` from synthesize — arch/adr recall related past decisions |
| **Skill router** | `/aisdlc-guide` — read-only; tells you which `aisdlc-*` to run and why |

**Emitted project skills** (`bedev`, `qa`, `reviewer`, …) behave like **Gomzy the expert CTO** for that role: short, sharp, ask-first, token-efficient, consistent output whether a junior or a principal invokes them.

---

## Prompt structure — ORBIT / SPARK / FOCUS

Every prompt in this kit follows one of three fixed shapes so output is consistent regardless of which skill, which model, or which teammate is running it. Full spec: [`lib/playbooks/prompt-structure.md`](lib/playbooks/prompt-structure.md).

| Level | Format | Applies to | Shape |
|---|---|---|---|
| 1 | **ORBIT** | `aisdlc-*` meta-commands (`prompt-set/*/SKILL.md`) | Objective → Reads → Build → Items out → Terms |
| 2 | **SPARK** | Emitted role skills (`lib/role-skills/*.md.tmpl`) | Style → Project context → Aim → Runbook → Keep honest |
| 3 | **FOCUS→STAGES** | Runtime scope-gathering inside every acting role | Find config → Orient tier → Clarify scope → Uncover grounding → State & proceed, then Understand → Plan → Implement → Verify → Hand off |

Checked by `./scripts/lint-prompt-structure.sh` (also run in CI). Anti-patterns it catches: pasting a playbook's checklist inline instead of referencing it, skipping the FOCUS reference, renaming section headers per-skill.

## Design decisions

Canonical record of important aisdlc choices (also see [`ROLLOUT.md`](ROLLOUT.md) and [`CONTRIBUTING.md`](CONTRIBUTING.md)):

| Decision | Rationale |
|---|---|
| **Single `VERSION` file** | One release number at repo root; static playbooks/templates carry no release stamp |
| **Org-agnostic** | Any team/company/project can adopt; no vendor branding in prompts |
| **One AI tool by default** | Most teams use Claude Code *or* Cursor *or* Copilot — multi-tool is explicit opt-in |
| **SOLID meta-skills** | Each `aisdlc-*` skill owns one pipeline step; shared rules live in `lib/playbooks/` |
| **Prompt-side enforcement** | Dev/reviewer skills enforce OWASP, lint, branch/PR rules via `<kb>/templates/engineering-standards.md` (team-owned; kit playbook of the same name holds only the generic mechanics) |
| **Standards live in the KB, not the kit** | `engineering-standards.md` and `pr-review-checklist.md` are rendered once at scaffold time, fully resolved, then team-edited going forward — a team never forks the kit to change a lint rule or a branch pattern |
| **`kbas-enforce` (opt-in)** | Teams that want git/CI blocking run it after onboard |
| **Greenfield needs architect** | Question Bank captures arch/NFR/stack decisions; tech lead answers, agent executes |
| **Consistent role output** | `{{persona_traits}}` + `{{output_contract}}` + playbooks — Gomzy expert CTO tone for every role |
| **ORBIT / SPARK / FOCUS prompt shapes** | Fixed, lint-checked section order at all 3 levels — same output shape whether a junior or senior runs the skill |

---

## Contributing

See [`CONTRIBUTING.md`](CONTRIBUTING.md). Summary:

- **Branching:** `feature/*`, `fix/*`, `docs/*` off `main`/`master`; PRs to default branch
- **Releases:** bump `VERSION`, update `ROLLOUT.md` §12, run `./scripts/tag-releases.sh`
- **Skills:** do not duplicate playbook content in individual skills — reference `lib/playbooks/`
- **Prompt structure:** new/edited `SKILL.md` and `*.md.tmpl` files must pass `./scripts/lint-prompt-structure.sh` (ORBIT / SPARK, see above)

---

## Status

MIT-licensed **KBAS** kit for AI-SDLC onboarding. Release **`v$(cat VERSION)`** — [Releases](https://github.com/Gautam17/kbas-kit/releases). See [`docs/vision-and-origin.md`](docs/vision-and-origin.md).
