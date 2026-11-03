# KBAS — Knowledge-base Agent Skills

> Turn your codebase into a team-wide AI expert — personalized per project, consistent across every developer and every AI tool.

[![npm](https://img.shields.io/npm/v/@ai-kbos/kbas-kit)](https://www.npmjs.com/package/@ai-kbos/kbas-kit)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![CI](https://github.com/ai-kbos/kbas-kit/actions/workflows/ci.yml/badge.svg)](https://github.com/ai-kbos/kbas-kit/actions/workflows/ci.yml)

---

## Why KBAS exists

Most teams use AI coding tools with generic prompts. A junior dev asking Claude about an endpoint gets different guidance than a senior asking Cursor about the same file — even on the same project, same day.

KBAS solves this by building a **knowledge base (KB) for your project** — architecture docs, tech specs, gap tracker, learned conventions — and then **emitting role-specific skills** from it. Every developer, on any AI tool, gets advice grounded in your actual codebase.

**The result:**
- Junior dev asking about auth gets the same guardrails as a senior.
- A reviewer skill that knows your OWASP rules and your coverage target.
- A backend skill that only uses your actual stack, not a generic Node/Python/Go template.
- Refresh your KB when the codebase changes. Re-emit when your standards change.

---

## Use cases

| Scenario | How KBAS helps |
|----------|---------------|
| New hire onboarding | Run `/aisdlc-guide` in their workspace — they get project-aware skills in minutes |
| Consistent code review | `/reviewer` skill knows your branch rules, OWASP subset, coverage bar, and open gaps |
| Brownfield audit | `/kbas-discover` deep-reads every service → tech-specs with anti-patterns, gaps, open questions |
| Multi-repo polyrepo | Single `agents.config.yaml` spans all repos; KB aggregates across them |
| Agentic AI systems | `agentdev` role: prompt versioning, model gateway enforcement, RAG tenant isolation |
| Post-acquisition codebase | `/kbas-migrate` ingests existing CLAUDE.md / Cursor rules / Copilot instructions |

---

## Prerequisites

**1. Folder layout** — KBAS is workspace-scoped. Your repos must share a parent folder:

```
workspace/
├── my-project/              ← where you run kbas-onboard
├── my-api/                  ← sibling service repo
├── my-frontend/             ← sibling service repo
└── my-project-kb/           ← KB repo (created by KBAS; commit + push it)
```

The KB (`my-project-kb/`) should be its own git repo — treat it like a living architecture doc, review it in PRs, keep it alongside your code repos.

**2. AI tool** — one of: [Claude Code](https://claude.ai/code), [Cursor](https://cursor.sh), or [GitHub Copilot](https://github.com/features/copilot) (pick one to start).

**3. Node.js ≥ 20** and **bash** (for `install.sh`).

---

## Install

```bash
npm install -g @ai-kbos/kbas-kit
kbas install        # symlinks skills → ~/.claude/skills/ (one-time per machine)
```

Or pin a release from source:

```bash
git clone https://github.com/ai-kbos/kbas-kit.git
cd kbas-kit && git checkout v3.1.1 && ./install.sh
```

---

## Three flows

### Flow 1 — Onboard a project

Run once, at the start of a project (or to bring an existing project into KBAS).

```
You                         KBAS
 │                            │
 ├─ /aisdlc-guide ──────────► detects state, recommends skill
 │                            │
 ├─ /kbas-onboard ──────────► asks Question Bank (stack, roles, compliance…)
 │   answer ~20 questions     │
 │                            ├─ writes  agents.config.yaml
 │                            ├─ creates <project>-kb/ (KB repo skeleton)
 │                            │
 │  [brownfield only]         │
 ├─ /kbas-discover ─────────► reads every service repo in parallel
 │                            ├─ writes  <kb>/services/<svc>/tech-spec.md
 │                            │          (architecture, APIs, gaps, anti-patterns)
 │                            │
 ├─ /kbas-synthesize ───────► rolls specs into ddd.md, gaps.md,
 │                            │  health.md, conventions.md
 │                            │
 └─ /kbas-generate ─────────► emits role skills to your AI tool
                              ├─ .claude/skills/<role>/SKILL.md
                              ├─ .cursor/rules/*.mdc + commands/
                              └─ .github/prompts/<role>.prompt.md
```

### Flow 2 — Daily skill usage

After onboard, every developer uses the emitted skills in their normal AI tool workflow:

```
Developer                   Emitted skill
 │                            │
 ├─ /bedev  ────────────────► knows your stack, your gaps, your standards
 ├─ /reviewer ──────────────► enforces your OWASP rules + coverage target
 ├─ /lld ───────────────────► scopes design work, links to ADRs
 ├─ /security ──────────────► threat-models against your compliance regimes
 └─ /adr ───────────────────► numbered decisions index, supersession tracking
```

Skills are **project-aware**: they read your KB's `tech-spec.md`, `gaps.md`, `engineering-standards.md`, and `conventions.md` before acting — not generic advice.

### Flow 3 — Keep in sync

```
Trigger                     Command             What it does
────────────────────────────────────────────────────────────────────
Code changed significantly  /kbas-refresh-kb    re-discovers changed services,
                                                diffs KB vs current code, flags drift

Standards/config changed    /kbas-refresh-skills re-emits role files from current KB

New kit release             /kbas-upgrade        runs migration script, bumps
                                                kbas_version, re-emits

Adding a new service        /kbas-add-service    scaffolds repo + KB entry

Importing existing rules    /kbas-migrate        ingests CLAUDE.md / .cursorrules
                                                / copilot-instructions into KB

Not sure which to run       /aisdlc-guide        detects state, recommends the
                                                right command and why
```

---

## Distributing skills to your team

KBAS emits skills **into your project repos** — they travel with the code:

```
my-project/
├── .claude/skills/          ← committed; Claude Code picks up automatically
│   ├── bedev/SKILL.md
│   ├── reviewer/SKILL.md
│   └── ...
├── .cursor/rules/           ← committed; Cursor auto-attaches via globs
│   ├── 10-bedev.mdc
│   └── ...
└── .github/prompts/         ← committed; Copilot uses these
    ├── bedev.prompt.md
    └── ...
```

When a teammate clones the repo, they get the skills immediately — no separate install step. Skills are checked-in, reviewed in PRs, and versioned alongside the code they describe.

**KB repo** — commit and push `<project>-kb/` as its own repo. Team members with access to the KB repo can run `/kbas-refresh-kb`, `/kbas-synthesize`, and `/kbas-generate` to pull in codebase changes and re-distribute updated skills.

---

## What's in a generated skill

Each emitted skill is a Markdown file tailored to your project. For example, `bedev` includes:

- **Your stack only** — languages, frameworks, data stores, test runner
- **Your top open gaps** — anti-patterns discovered in your code (S1/S2), capped at 10
- **Your conventions** — patterns promoted from `conventions.md` (observed across services)
- **Your security baseline** — OWASP rules + coverage target from `engineering-standards.md`
- **Scope floor** — self-deflects for trivial changes (< N files / LOC), keeping token spend rational
- **Destructive-ops guardrail** — requires `CONFIRM <resource> in <env>` before blast-radius commands

None of this is in the kit itself. It's computed from your `agents.config.yaml` + KB on each `/kbas-generate` run.

---

## Prompt structure (ORBIT / SPARK / FOCUS)

Every prompt in KBAS follows one of three fixed shapes — consistent output regardless of which skill, model, or developer runs it:

| Level | Format | Applies to |
|-------|--------|-----------|
| 1 | **ORBIT** | `/kbas-*` meta-commands — Objective → Reads → Build → Items out → Terms |
| 2 | **SPARK** | Emitted role skills — Style → Project context → Aim → Runbook → Keep honest |
| 3 | **FOCUS→STAGES** | Runtime scope chain inside every acting role — 5-stage Understand→Plan→Implement→Verify→Hand off |

Enforced by `./scripts/lint-prompt-structure.sh` (runs in CI on every PR). Anti-patterns it catches: inlining playbook content instead of referencing it, missing FOCUS pointer, renamed section headers.

Full spec: [`lib/playbooks/prompt-structure.md`](lib/playbooks/prompt-structure.md).

---

## Engineering standards and governance

KBAS separates **prescribed rules** (your team's policy) from **observed conventions** (what your code actually does):

| Artifact | Who owns it | How it's created | Lifecycle |
|----------|-------------|-----------------|-----------|
| `<kb>/templates/engineering-standards.md` | Your team | Scaffolded once from your config, then team-edited | Category B — never re-rendered by KBAS |
| `<kb>/conventions.md` | KBAS (synthesized) | Mined from every service's tech-spec §12, promoted Candidate→Established | Re-synthesized on every refresh |
| `<kb>/gaps.md` | KBAS + team | Discovered anti-patterns + team-added items | Updated on refresh; closed manually |
| `<kb>/health.md` | KBAS | Risk Index + Quality Index + Efficiency Index | Re-computed on refresh |

Reviewer and dev skills read `engineering-standards.md` as a lighthouse file on every invocation — changes your team makes there propagate to AI behavior on the next skill invocation, no re-emit needed.

---

## Best practices

- **One KB per workspace** — not one per service. The KB's value is cross-service synthesis.
- **Commit the KB** — `<project>-kb/` should be its own repo, reviewed in PRs like any architecture doc.
- **Commit emitted skills** — `.claude/skills/`, `.cursor/rules/`, `.github/prompts/` travel with the code.
- **Refresh after significant code changes** — `/kbas-refresh-kb` keeps tech-specs and gaps current.
- **Don't hand-edit emitted skills** — edit `agents.config.yaml` or the KB instead, then re-emit. KBAS archives your edits before overwriting.
- **Keep one AI tool per project** (to start) — multi-tool is supported but adds overhead.
- **Run `/aisdlc-guide` when in doubt** — it reads your workspace state and recommends the right next command.

---

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). PRs welcome.

- Branch off `master`: `feature/*`, `fix/*`, `docs/*`
- Bump `VERSION` + add a row to `ROLLOUT.md §12` for any release
- New/edited `SKILL.md` or `*.md.tmpl` must pass `./scripts/lint-prompt-structure.sh`
- Do not duplicate playbook content in individual skills — reference `lib/playbooks/`

---

## License

MIT © Gautam V — [ai-kbos/kbas-kit](https://github.com/ai-kbos/kbas-kit)
