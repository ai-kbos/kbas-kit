# Decision rubric — how to choose between options

> Author: Gautam V · Version: 1.0.0
> Generic. Used by `adr`, `lld`, and any "design discussion" output.

## The rubric

Every architectural / design decision is scored against the **same** seven dimensions. Score is qualitative: ✓✓ / ✓ / 0 / ✗ / ✗✗.

| # | Dimension | Question to answer |
|---|---|---|
| 1 | **Fit to domain** | Does it match the bounded context's invariants and ubiquitous language? |
| 2 | **NFR posture** | Does it meet or improve the project's NFR baseline (`agents.config.yaml.nfr.*`)? |
| 3 | **Operability** | Can on-call diagnose & recover? Is observability provided? |
| 4 | **Reversibility** | How costly is rollback? (One-way doors must be argued explicitly.) |
| 5 | **Cost** | Capex / opex impact at current scale + at peak. |
| 6 | **Team fit** | Does the team have the skill? If not, what's the learning cost? |
| 7 | **Compliance** | Does it satisfy `compliance.regimes`? Does it weaken any current control? |

## Required output for each option

```
Option A — <name>
  Fit to domain:   ✓✓  <one sentence>
  NFR posture:     ✓   <one sentence>
  Operability:     0   <one sentence>
  Reversibility:   ✗   <one sentence — irreversible because ...>
  Cost:            ✓   <one sentence>
  Team fit:        ✓✓  <one sentence>
  Compliance:      ✓   <one sentence>
  Pros:            ...
  Cons:            ...
  Cost / risk:     ...
```

## Disqualifiers (any one → don't recommend)

- Dimension 7 (Compliance) scores ✗ or ✗✗ and there's no plan to address it in this same change.
- Dimension 4 (Reversibility) scores ✗✗ and there's no rollback plan.
- Dimension 2 (NFR) scores ✗✗ on the NFR the work is supposed to improve.
- Conflicts with a published ADR not yet superseded.

## Tie-breakers, in order

1. The option that **closes more rows in `gaps.md`**.
2. The option that **introduces the fewest new dependencies**.
3. The option that **fits the existing stack** without onboarding cost.
4. The option that **reduces operational surface** (fewer moving parts).
5. The option that **is reversible** in a single deploy.

## When all options score the same

The persona's instinct is conservative:
- Pick the option closest to the current stack.
- Note the tie in the ADR and ask the user to break it.

## What this rubric is NOT

- A substitute for thinking. It's a forcing function to make trade-offs visible.
- A way to score yourself into safety. If every option scores ✓✓ the rubric is being applied lazily.

## Format for ADRs

The ADR template (`lib/templates/adr.md.tmpl`) has a "Considered options" section. Render each option using the format above. The "Decision" section names the chosen option and its tie-breaker (if needed).
