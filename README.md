# KBAS — Knowledge-base Agent Skills

> AI-assisted SDLC onboarding for any team, any stack, any AI coding tool.

[![npm](https://img.shields.io/npm/v/@ai-kbos/kbas-kit)](https://www.npmjs.com/package/@ai-kbos/kbas-kit)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![CI](https://github.com/ai-kbos/kbas-kit/actions/workflows/ci.yml/badge.svg)](https://github.com/ai-kbos/kbas-kit/actions/workflows/ci.yml)

**KBAS** gives your team a shared "CTO brain" that knows your project — its architecture, gaps, standards, and conventions — so every dev gets the same high-quality, context-aware guidance regardless of their experience level or which AI tool they use.

Works with **Claude Code**, **Cursor**, and **GitHub Copilot** from a single canonical config.

---

## Quick start

```bash
npm install -g @ai-kbos/kbas-kit
```

Then in any project directory:

```
/aisdlc-guide      # ← start here: detects what your project needs and routes you
/kbas-onboard      # first-time setup (greenfield or brownfield)
```

---

## What you get

| Artifact | What it is |
|----------|-----------|
| `agents.config.yaml` | Single config: your stack, roles, conventions, compliance scope |
| `<project>-kb/` | Knowledge base — architecture docs, tech specs, gap tracker, health score |
| Role skills | `bedev`, `fedev`, `reviewer`, `qa`, `security`, `arch`, … emitted to your AI tool |
| `/kbas-*` commands | Onboard, discover, synthesize, generate, refresh, upgrade — one job each |

All emitted skills embed **your** stack, standards, and gaps — not generic prompts.

---

## How it works

```
/kbas-onboard   → asks Question Bank → writes agents.config.yaml
/kbas-discover  → reads your code   → writes tech-spec.md per service (brownfield)
/kbas-synthesize → rolls specs into → ddd.md, gaps.md, health.md, conventions.md
/kbas-generate  → renders          → .claude/skills/, .cursor/rules/, .github/prompts/
```

Keep things fresh:

```
/kbas-refresh-kb      # code changed? re-discover + diff KB
/kbas-refresh-skills  # config or KB changed? re-emit role files
/kbas-upgrade         # new kit release? migrate config + re-emit
```

Not sure which to run? **`/aisdlc-guide`** tells you.

---

## Install

**npm (recommended):**

```bash
npm install -g @ai-kbos/kbas-kit
kbas install   # symlinks skills into ~/.claude/skills/
```

**Git (pin to a release):**

```bash
git clone https://github.com/ai-kbos/kbas-kit.git
cd kbas-kit && git checkout v3.1.0
./install.sh
```

**Skip postinstall** when adding to a project's devDependencies:
```bash
KBAS_SKIP_POSTINSTALL=1 npm install
```

---

## Key design principles

- **Ask first, write second.** Every skill dry-runs by default.
- **One canonical source.** `agents.config.yaml` + `<project>-kb/` drive everything. Tool files are *emitted*, never hand-edited.
- **Your standards, not ours.** `<kb>/templates/engineering-standards.md` is scaffolded once and team-owned from there.
- **Consistent persona everywhere.** `Gomzy the CTO > <role>` — short, sharp, no fluff, NFR-aware.

---

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). PRs welcome.

- Branch off `main`/`master`; name it `feature/*`, `fix/*`, or `docs/*`
- Bump `VERSION` + add a row to `ROLLOUT.md §12` for releases
- New/edited prompt files must pass `./scripts/lint-prompt-structure.sh`

---

## License

MIT © Gautam V — [ai-kbos/kbas-kit](https://github.com/ai-kbos/kbas-kit)
