# aisdlc — AI-SDLC onboarding prompt-set (Photon)

Reusable AI-SDLC onboarding for any Photon project — greenfield or brownfield, single repo or polyrepo, any arch style.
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
aisdlc-onboard
  ├─ asks the fixed Question Bank (lib/questions.yaml)
  ├─ writes <workspace>/agents.config.yaml      ← canonical source
  └─ creates <project>-kb/                      ← per-project KB repo (sibling)

aisdlc-discover           (brownfield only — deep, parallel per-repo)
  └─ <project>-kb/services/<svc>/tech-spec.md

aisdlc-discover-infra
  └─ <project>-kb/infra/landscape.md

aisdlc-synthesize
  ├─ <project>-kb/ddd.md             (only if arch style ∈ ddd/modular/event)
  ├─ <project>-kb/ms-boundary.md     (only if microservices)
  └─ <project>-kb/gaps.md            (always for brownfield)

aisdlc-scaffold-skills
  └─ <workspace>/.claude/skills/<role>/SKILL.md    (9 role prompts, persona-aware)

aisdlc-emit
  ├─ <workspace>/.claude/skills/...       (Claude Code)
  ├─ <workspace>/.cursor/rules/*.mdc + .cursor/commands/<role>.md
  └─ <workspace>/.github/copilot-instructions.md + .github/prompts/<role>.prompt.md
```

Maintenance:

```
aisdlc-refresh         — re-discover + diff against last snapshot, propose ADRs
aisdlc-add-service     — onboard a new repo into existing workspace
aisdlc-migrate         — ingest pre-existing CLAUDE.md / .cursor/rules / copilot-instructions
                         into agents.config.yaml, then re-emit canonically
```

Every skill has the persona pre-applied: **dry-run by default**, **explicit confirm before any destructive write**.

---

## Layout

```
aisdlc/
├── README.md                  # this file
├── install.sh                 # symlinks prompt-set/* into ~/.claude/skills/
├── persona.md                 # Gomzy — single source of persona text
├── prompt-set/                # user-level META prompts (Claude Code SKILL.md format)
│   ├── aisdlc-onboard/
│   ├── aisdlc-scaffold-kb/
│   ├── aisdlc-discover/
│   ├── aisdlc-discover-infra/
│   ├── aisdlc-synthesize/
│   ├── aisdlc-scaffold-skills/
│   ├── aisdlc-emit/
│   ├── aisdlc-migrate/
│   ├── aisdlc-refresh/
│   └── aisdlc-add-service/
├── lib/
│   ├── questions.yaml                       # fixed onboarding question bank
│   ├── aisdlcignore.md                      # .aisdlcignore syntax + merge order
│   ├── defaults/aisdlcignore                  # built-in excludes (deps, build, .git, …)
│   ├── arch-styles.md                       # per-arch emit matrix
│   ├── schema/agents.config.schema.json     # JSON-schema for canonical source
│   ├── templates/                           # KB content templates ({{ placeholders }})
│   │   ├── kb-readme.md.tmpl
│   │   ├── claude-md.tmpl                   # workspace CLAUDE.md
│   │   ├── tech-spec.md.tmpl
│   │   ├── ddd.md.tmpl
│   │   ├── ms-boundary.md.tmpl
│   │   ├── gaps.md.tmpl
│   │   ├── infra-landscape.md.tmpl
│   │   ├── adr.md.tmpl
│   │   ├── lld.md.tmpl
│   │   ├── pr-review-checklist.md.tmpl
│   │   └── aisdlcignore.tmpl                # workspace .aisdlcignore template
│   ├── role-skills/                         # ROLE prompt templates (rendered into workspaces)
│   │   ├── adr.md.tmpl
│   │   ├── lld.md.tmpl
│   │   ├── bedev.md.tmpl
│   │   ├── fedev.md.tmpl
│   │   ├── fsdev.md.tmpl
│   │   ├── reviewer.md.tmpl
│   │   ├── devops.md.tmpl
│   │   ├── security.md.tmpl
│   │   └── data.md.tmpl
│   └── emitters/                            # how to render the canonical source per tool
│       ├── claude.md
│       ├── cursor.md
│       └── copilot.md
└── examples/
    └── otc.agents.config.yaml               # OTC = real reference instance
```

---

## Install (per machine)

```bash
cd aisdlc
./install.sh                   # symlinks prompt-set/* → ~/.claude/skills/
                               # symlinks lib/         → ~/.claude/skills/_aisdlc-lib/
```

Then in any project workspace:

```
> /aisdlc-onboard
```

Each workspace gets a **`.aisdlcignore`** at the root (gitignore syntax). Discovery, infra discovery, and refresh hashes skip matched paths. Built-in defaults always apply unless disabled in `agents.config.yaml` → `discovery.ignore`. See `lib/aisdlcignore.md`.

(or invoke the skill via Cursor/Copilot once `aisdlc-emit` has run there.)

---

## Determinism guarantees (why this stops drift)

| Risk | Mitigation |
|---|---|
| Free-form questions → divergent output | Pinned `lib/questions.yaml`, same order, same wording |
| Free-form discovery prompt | Pinned subagent prompt in `aisdlc-discover/SKILL.md` |
| Template drift | Templates live in `lib/templates/`; meta-skills must read, fill, emit — never improvise |
| Stale state | `aisdlc-refresh` snapshots tech-specs and shows a diff |
| Tool divergence | Single canonical source (`agents.config.yaml` + `<project>-kb/*.md`); tool-specific files are emitted, never hand-edited |

---

## Hard rules (Gomzy)

1. **Ask, don't assume.** Every meta-skill runs the question flow first.
2. **Dry-run by default.** Show the file plan, ask to confirm, then write.
3. **One canonical source.** If a fact lives in two places, the emitter is wrong.
4. **Lighthouse files first.** Skills always read `agents.config.yaml`, the KB's `ddd.md` (if present), `ms-boundary.md` (if present), `gaps.md` (if present), and the relevant `tech-spec.md` before doing anything.
5. **Refresh, don't re-onboard.** If something changed, run `aisdlc-refresh`.

---

## Status

This is the **seed** of the `aisdlc` repo. It currently lives inside the `otc` workspace
because that's where it was authored, but it is intended to be lifted to its own repo
(suggested name: `aisdlc-photon` or `photon-aisdlc`) and shared across teams.
