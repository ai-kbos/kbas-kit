---
name: "Bug report"
about: A skill, template, pipeline, or install step produces wrong, broken, or missing output
title: "bug(<surface>): <one-line description>"
labels: ["bug", "triage"]
assignees: ''
type: Bug
---

<!--
  AI-TRIAGE NOTE: This template is structured for both human and AI consumption.
  Fill every section. Use "N/A" if a section does not apply — do not delete sections.
  Maintainers and AI tools use the structured fields to route, reproduce, and fix issues.
-->

## Describe the bug

<!-- A clear, specific description of what is wrong. What did the kit do? What should it have done? -->

## Affected surface

<!-- Check all that apply -->

- [ ] `prompt-set/` meta-skill (e.g. `/kbas-onboard`, `/kbas-cleanup`, `/aisdlc-guide`)
- [ ] `lib/role-skills/` emitted role template (e.g. `lld`, `bedev`, `fedev`, `reviewer`)
- [ ] `lib/templates/` KB artifact template (e.g. `lld.md.tmpl`, `tech-spec.md.tmpl`)
- [ ] `lib/playbooks/` playbook (e.g. `consumer-usage.md`, `lld-complexity-split.md`)
- [ ] `lib/schema/agents.config.schema.json` — schema validation
- [ ] `lib/emitters/` — emit target output (Claude / Cursor / Copilot / Codex / Windsurf)
- [ ] `lib/migrations/` — upgrade / migration script
- [ ] `install.sh` / `bin/postinstall.cjs` — install or symlink failure
- [ ] `kbas-generate` pipeline — wrong or missing KB file produced
- [ ] `kbas-refresh-kb` / `kbas-refresh-skills` — stale or incorrect refresh
- [ ] Generated KB content (tech-spec, gaps, health, LLD, ADR)
- [ ] Other: <!-- describe -->

## Skill or file name

<!-- Exact path or command. e.g. `prompt-set/kbas-onboard/SKILL.md`, `/kbas-cleanup`, `lib/role-skills/lld.md.tmpl` -->

## Steps to reproduce

<!--
  Be KBAS-specific: which command, which config, which output file.
  Example:
  1. Clone kit at v3.2.0
  2. Run ./install.sh in a workspace with the agents.config.yaml below
  3. Invoke /kbas-onboard
  4. Observe: generated lld.md.tmpl is missing §2.1 epic intake table
-->

1.
2.
3.

## Expected behaviour

<!-- What should the skill/template/pipeline have produced? Quote the relevant section if applicable. -->

## Actual behaviour

<!-- Paste the wrong output, error message, or missing section. Screenshots welcome. -->

```
<!-- paste output or error here -->
```

## Environment

| Field | Value |
|---|---|
| Kit version (`cat VERSION`) | |
| Node.js version (`node -v`) | |
| OS | |
| AI tool + version (e.g. Claude Code 1.x, Cursor 0.4x) | |
| Emit target(s) affected (`agents.config.yaml.emit_targets`) | |
| Install method (`npm install` / `git clone` / `./install.sh`) | |

## Relevant `agents.config.yaml` snippet

<!--
  Paste ONLY the fields relevant to the bug (arch.styles, stack, emit_targets, skills.roles, conventions).
  Remove any secrets or private paths. Use placeholders like <YOUR_PROJECT_NAME>.
-->

```yaml
# paste snippet here
```

## Arch style(s) of the project being onboarded

<!-- e.g. library_sdk, microservices, monolith, frontend_spa — from agents.config.yaml.arch.styles -->

## Have you tried?

- [ ] Running `./install.sh` again after updating the kit
- [ ] Running `/kbas-refresh-skills` (regenerates emitted skills from current config + KB)
- [ ] Checking if a hand-edit to a generated file is causing the mismatch
- [ ] Reproducing on the latest kit version

## Workaround (if any)

<!-- Describe any temporary workaround you found. -->

## Related issues / PRs / LLDs

<!-- Link any related GitHub issues, PRs, or LLD-NNNN artifact ids. -->

## Additional context

<!-- Anything else that helps reproduce or understand this bug — logs, KB tree output, diff of wrong vs expected file, etc. -->
