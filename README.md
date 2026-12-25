# KBAS — Knowledge-base Agent Skills

> Turn your codebase into a team-wide AI expert — personalized per project, consistent across every developer and every AI tool.

[![npm](https://img.shields.io/npm/v/@ai-kbos/kbas-kit)](https://www.npmjs.com/package/@ai-kbos/kbas-kit)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![CI](https://github.com/ai-kbos/kbas-kit/actions/workflows/ci.yml/badge.svg)](https://github.com/ai-kbos/kbas-kit/actions/workflows/ci.yml)

**Documentation:** open [`docs/index.html`](docs/index.html) in a browser (full guide), or [view on GitHub](https://github.com/ai-kbos/kbas-kit/blob/master/docs/index.html).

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

**4. Roles in the room** — greenfield: architect or tech lead should answer the Question Bank with you. Brownfield: someone who knows repo boundaries and compliance scope.

---

## Install and setup

Setup is **two layers**: install the **kit on your machine once**, then **onboard each project** in its workspace.

### A. One-time — kit on your machine

Meta-commands (`/kbas-onboard`, `/kbas-discover`, …) live in your user skills directory. Role skills (`/bedev`, `/reviewer`, …) are **generated into each project** later.

**Option 1 — npm (recommended)**

```bash
npm install -g @ai-kbos/kbas-kit
kbas install
```

**Option 2 — git clone**

```bash
git clone https://github.com/ai-kbos/kbas-kit.git ~/kbas-kit
cd ~/kbas-kit && git checkout v$(cat VERSION)
./install.sh
```

**Verify (Claude Code)** — you should see folders under `~/.claude/skills/`:

- `kbas-onboard`, `kbas-generate`, `kbas-discover`, …
- `_kbas-lib` → kit templates, playbooks, question bank

**Verify (Cursor)** — Cursor loads the same `~/.claude/skills/` tree, so `/kbas-onboard` works after install. After onboard, the project also gets `.cursor/commands/<role>.md` for role skills (`/bedev`, `/reviewer`, …).

**Verify (GitHub Copilot)** — `kbas install` also links the same folders under `~/.copilot/skills/`. Open a **new** Copilot Chat (agent mode) and type `/kbas-onboard`. Role skills (`/bedev`, `/lld`, …) still come from `.github/prompts/<role>.prompt.md` after `/kbas-generate`. Claude/Cursor only: `KBAS_TARGETS=claude kbas install`. Remove kit links: `./install.sh --uninstall`.

Kit maintainers after `git pull` in the clone:

```bash
cd ~/kbas-kit && ./scripts/kit-sync.sh
```

### B. Per project — workspace on disk

1. Create a parent folder (your “workspace root”).
2. Put the **orchestrator repo** there (monorepo root, or a thin “platform” repo). This is where `agents.config.yaml` will live.
3. For **polyrepo**, clone or create **sibling** service repos next to it (paths in config point at `../my-api`, etc.).
4. Open the **orchestrator folder** in your AI IDE (Cursor / Claude Code / VS Code + Copilot).

Example — greenfield polyrepo:

```bash
mkdir -p ~/work/acme-billing && cd ~/work/acme-billing
git init acme-platform && cd acme-platform    # orchestrator; onboard runs here
# optional: mkdir ../acme-api ../acme-web and init git when onboard scaffolds them
```

Example — brownfield:

```bash
mkdir -p ~/work/billing && cd ~/work/billing
git clone git@github.com:your-org/billing-web.git
git clone git@github.com:your-org/billing-api.git
git clone git@github.com:your-org/billing-kb.git   # if KB already exists
cd billing-web   # or a dedicated “platform” repo if you use one
```

### C. Per project — run onboard

| Step | What you do | What KBAS produces |
|------|-------------|-------------------|
| 1 | Invoke onboard (command or prompt below) | Question Bank (~20+ topics; more if domain needs it) |
| 2 | Answer questions; confirm dry-run file plan | `agents.config.yaml` |
| 3 | Confirm writes | `<project>-kb/` git repo skeleton |
| 4 | (Brownfield) confirm discover | `services/<svc>/tech-spec.md` per repo |
| 5 | Chained synthesize + generate | `ddd.md`, `gaps.md`, `health.md`, `conventions.md`, emitted skills |

**Slash commands (when installed as skills)**

| Tool | Typical invoke |
|------|----------------|
| Claude Code | `/aisdlc-guide` then `/kbas-onboard` |
| Cursor | `/kbas-onboard` (after `.cursor/commands/` exists) or Agent + prompt below |
| Copilot | `/kbas-onboard` in prompt file workflow |

**Natural-language prompts (copy/paste into Agent chat)**

Use these if slash commands are not wired yet. They should trigger the same `kbas-onboard` skill behavior (Question Bank, dry-run, confirm before write).

**Greenfield — full setup**

```text
/kbas-onboard

This is a greenfield project: <one-line domain, e.g. B2B subscription billing for SaaS vendors>.

Help me set up the repo layout, the knowledge base, and AI-SDLC (KBAS):
- Walk the full Question Bank in order; ask every section that applies.
- Ask extra follow-up questions for anything ambiguous (NFRs, compliance, repo layout, roles).
- Propose greenfield service repos and KB path; scaffold missing repo folders if we agree.
- Dry-run first: show the file plan, then wait for my confirm before writing.
- Primary AI tool: <cursor | claude | copilot>.
- Roles we need: <e.g. bedev, fedev, reviewer, qa, arch, security>.
```

**Brownfield — existing code**

```text
/kbas-onboard

Brownfield: we already have code in this workspace.

Domain: <…>. Repos: <list folder names or monorepo tool>.

Run the Question Bank; pre-fill from what you detect on disk. Ask me to confirm anything uncertain.
After config + KB scaffold: run discover → synthesize → generate (dry-run each destructive step).
Do not skip compliance, stack, or repo boundary questions.
```

**Short “just onboard me”**

```text
/aisdlc-guide

I’m new here. Detect whether this workspace is onboarded; if not, tell me to run /kbas-onboard and what to prepare (folder layout, architect in the room).
```

**After onboard — optional enforcement**

```text
/kbas-enforce

We finished onboard. Propose PR template, hooks, and CI gates from our KB engineering-standards — dry-run first.
```

### D. Per project — commit and share

```bash
# In orchestrator repo
git add agents.config.yaml CLAUDE.md .claude/ .cursor/ .github/ .kbas/
git commit -m "chore: KBAS onboard — agents.config + emitted skills"

# KB is its own repo
cd ../<project>-kb
git init   # if new
git add . && git commit -m "chore: initial KB scaffold"
git remote add origin git@github.com:<org>/<project>-kb.git
git push -u origin main
```

**Teammate setup** — clone orchestrator + service repos + KB repo; install kit on their machine (`npm i -g @ai-kbos/kbas-kit && kbas install`) only if they need **meta-commands** locally. Emitted **role** skills already live in the repo they cloned.

### E. Checklist

- [ ] Kit installed (`kbas install` or `./install.sh`)
- [ ] Workspace folder layout matches polyrepo/monorepo plan
- [ ] `/kbas-onboard` completed and `agents.config.yaml` committed
- [ ] `<project>-kb/` is a git repo and pushed
- [ ] Emitted skills committed under orchestrator (and/or each service repo if you emit there)
- [ ] Brownfield: `/kbas-discover` + synthesize finished; `gaps.md` reviewed
- [ ] Team knows: daily work = `/bedev`, `/reviewer`, … not re-running onboard

**Upgrading from aisdlc 2.x (`aisdlc_version` in config)?** Open the **project workspace** (where `agents.config.yaml` lives), not the kit clone. Ensure kit is installed (`kbas install` or `npm i -g @ai-kbos/kbas-kit`). Optional: `export KBAS_KIT_ROOT=~/kbas-kit`. Run `/kbas-upgrade` — it resolves KB from `project.kb_path` and uses migration `2.2.0-to-3.0.0.md` when pinned below 2.5.0.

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
