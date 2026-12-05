---
name: "Skill / KB quality"
about: Generated skill is confusing, bloated, missing a gate, or misaligned with project reality — hurts AI output quality or token efficiency
title: "quality(<skill>): <one-line description>"
labels: ["skill-quality", "triage"]
assignees: ''
type: Bug
---

<!--
  AI-TRIAGE NOTE: Structured for both human and AI consumption.
  Skill quality issues directly affect AI tool output — they are product bugs, not style nits.
  Fill every section. Use "N/A" where not applicable.
-->

## Affected skill or KB file

<!-- Exact path. e.g. `.claude/skills/lld/SKILL.md`, `lib/role-skills/reviewer.md.tmpl`, `lib/playbooks/consumer-usage.md` -->

## Kit version (`cat VERSION`)

## Quality dimension affected

<!-- Check all that apply -->

- [ ] **Completeness** — required section or rule is missing
- [ ] **Correctness** — instruction is wrong or leads AI in the wrong direction
- [ ] **Token efficiency** — content that is never consumed; duplicates; inline prose that should be a reference
- [ ] **Traceability** — missing LLD/ADR/gap citation; AI cannot ground its output
- [ ] **Testability** — no concrete test cases; AI produces unverifiable output
- [ ] **Grounding** — skill invents project-specific facts instead of reading lighthouse files
- [ ] **Consistency** — contradicts another skill, playbook, or template
- [ ] **DX / clarity** — confusing wording, ambiguous instruction, missing example
- [ ] Other: <!-- describe -->

## What is wrong?

<!--
  Be specific. Quote the exact section, rule number, or prose that is the problem.
  Example: "lld.md.tmpl Stage 2 says 'fill every section' but does not mention the new
  §2.1 epic intake table introduced in 3.2.0 — AI skips it."
-->

## What should it say / do instead?

<!-- Proposed replacement text or behaviour. Use a code block if quoting template content. -->

```
<!-- paste proposed fix here if you have one -->
```

## Observed AI behaviour caused by this issue

<!--
  How does the bad skill content manifest in real AI output?
  Example: "Claude omits the ask-log entirely and writes an LLD with zero story references."
-->

## Reproduce

<!--
  Which command / workflow triggers this?
  Example: "1. Invoke /lld on a 6-story epic. 2. AI skips Stage 1.5 complexity check."
-->

1.
2.

## Impact severity

- [ ] **S1 — Blocks** (AI produces wrong artefact; dev ships bad code or breaks contract)
- [ ] **S2 — High** (AI skips a required gate; output is incomplete or misleading)
- [ ] **S3 — Medium** (wasteful, confusing, or inconsistent; output is usable but degraded)

## Emit target(s) affected

<!-- e.g. Claude Code, Cursor, Copilot, all -->

## Token impact estimate

- [ ] Inflation (content that shouldn't be there)
- [ ] Deflation / missing (content that is absent)
- [ ] No token impact — logic/correctness only

## Related issues / LLDs / ADRs

## Additional context

<!-- Screenshots of bad AI output, diff of what the skill produces vs what it should, or anything else. -->
