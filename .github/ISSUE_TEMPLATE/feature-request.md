---
name: "Feature request"
about: Propose a new skill, role template, playbook, arch-style, schema field, or pipeline capability
title: "feat(<surface>): <one-line description>"
labels: ["enhancement", "triage"]
assignees: ''
type: Feature
---

<!--
  AI-TRIAGE NOTE: Structured for both human and AI consumption.
  Fill every section. Use "N/A" where not applicable — do not delete sections.
  The "Affected surface" and "Semver estimate" fields are used by maintainers to route and prioritise.
-->

## Problem statement

<!--
  What problem does this solve? Be specific about the workflow pain point.
  Example: "When working on a large epic with 10+ stories, /lld produces one massive file that
  is too large to review or use as AI context. There is no mechanism to split it by subdomain."
-->

## Proposed solution

<!--
  Describe what you want the kit to do. Be as concrete as possible.
  Example: "Add a lld-complexity-split.md playbook and a Stage 1.5 step in lld.md.tmpl that
  fires a decomposition plan when ≥ 3 bounded contexts are detected."
-->

## Affected surface

<!-- Check all that apply -->

- [ ] New meta-skill in `prompt-set/` (e.g. new `/kbas-*` command)
- [ ] New or modified role-skill template in `lib/role-skills/`
- [ ] New or modified KB artifact template in `lib/templates/`
- [ ] New or modified playbook in `lib/playbooks/`
- [ ] New or modified emitter in `lib/emitters/` (Claude / Cursor / Copilot / Codex / Windsurf)
- [ ] `lib/schema/agents.config.schema.json` — new or changed field
- [ ] `lib/arch-styles.md` — new arch style or emit-matrix row
- [ ] `lib/questions.yaml` — new onboarding question
- [ ] `install.sh` / `bin/` — install or CLI change
- [ ] `lib/migrations/` — migration script for existing projects
- [ ] Documentation / README only
- [ ] Other: <!-- describe -->

## Use case

<!--
  Who benefits and in what workflow?
  Example: "Teams onboarding large enterprise projects with 5+ microservices. Currently they
  get a single monolithic LLD that is 800+ lines and unprocessable by AI tools."
-->

**Who:** <!-- e.g. "Teams with large epics", "Solo developers on library projects" -->
**Workflow step:** <!-- e.g. "LLD authoring", "KB refresh", "Post-upgrade cleanup" -->
**Frequency:** <!-- e.g. "Every sprint", "Once at onboarding", "On major version upgrades" -->

## Semver estimate

<!--
  patch = emitted output for UNCHANGED agents.config.yaml is byte-identical
  minor = additive only; existing consumers unaffected
  major = breaking; requires lib/migrations/<from>-to-<to>.md
-->

- [ ] `patch` — no output diff for existing configs
- [ ] `minor` — additive; existing consumers unaffected
- [ ] `major` — breaking; migration script required

## Alternatives considered

<!--
  What other approaches did you consider? Why do you prefer the proposed solution?
  Include: existing workarounds, different surface areas, config-only solutions.
-->

## Prior art / inspiration

<!-- Links to similar features in other AI dev tools, prior discussions, related issues. -->

## Vision alignment

<!--
  KBAS vision anchors (self-check before submitting):
  1. Repeatability over one-off
  2. Ground, don't invent — skills emit project reality, not generic advice
  3. KBAS grounds *how* roles produce artifacts; it doesn't reinvent the artifacts
  4. Semver is a trust contract
  5. DX is the product — friction and token overhead are bugs

  Does this feature advance or regress any anchor? Note briefly.
-->

## Willing to open a PR?

- [ ] Yes — I'll open a PR (please link the LLD or design sketch below)
- [ ] Yes — with guidance / pairing
- [ ] No — submitting for maintainer consideration

## Additional context

<!-- Mockups, example agents.config.yaml, desired output snippets, related LLD-NNNN / ADR-NNNN ids, or anything else. -->
