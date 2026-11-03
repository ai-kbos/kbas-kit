# Scope floor — when NOT to invoke an SDLC skill

> Author: Gautam V
> Generic. Used by every implementing role (`bedev`, `fedev`, `fsdev`, `data`, `devops`) and by `kbas-enforce` CI. Thresholds come from `agents.config.yaml.conventions.scope_floor`; the conditions themselves are fixed.

## Why

SDLC skills (pre-flight + lighthouse reads + playbooks) cost tokens and pull the developer out of the code. Trivial fixes — one-file typos, log-string tweaks, covered-by-existing-test buglets — should stay **manual**. The developer stays in control, stays aware of the change, and the monthly token budget is reserved for work that needs the framework.

This playbook is the **objective floor**. Below it → skill self-deflects. Above it → skill runs (with tiered pre-flight per `pre-flight-protocol.md` Step 0.5).

## Relationship to ask-vs-act

The floor is the **inverse** of the hard-ASK triggers in `ask-vs-act.md`. If **none** of those triggers would fire *and* the size thresholds hold, the change is below the floor. Do not invent a parallel decision tree — reuse that logic.

## Below-floor criteria (ALL must hold)

A change is **below the KBAS scope floor** when every condition is true:

1. **Size** — touches ≤ `conventions.scope_floor.max_files` files **and** ≤ `conventions.scope_floor.max_loc` lines changed (defaults: `1` file, `25` LOC).
2. **No contract impact** — no public API / schema / event-contract change (see `ask-vs-act.md` §Contract impact).
3. **No boundary impact** — no cross-context write, new published/consumed event, or new inter-service dependency (see `ask-vs-act.md` §Boundary impact).
4. **No NFR impact** — does not worsen latency / throughput / availability vs baseline; no new external call without timeout/retry (see `ask-vs-act.md` §NFR impact).
5. **No compliance impact** — does not touch PII / regulated data / audit surfaces (see `ask-vs-act.md` §Compliance impact).
6. **No stack divergence** — no new dependency, tool, or persistence engine (see `ask-vs-act.md` §Stack divergence).
7. **Test coverage** — covered by an **existing** test, or trivially testable without a new suite.

If **any** condition fails → the change is **above the floor**. Run the skill.

## When the floor is disabled

If `conventions.scope_floor.enabled: false`, skip this gate entirely. The skill proceeds to tiered pre-flight. Prefer leaving it enabled; disable only for teams that have an explicit alternate policy.

## Deflection response (verbatim)

When below the floor, the skill replies with **exactly one line** and stops:

```
Below KBAS scope floor — fix manually, no skill needed.
```

- Do **not** run pre-flight.
- Do **not** read lighthouse files or playbooks.
- Do **not** ask clarifying questions about the change.
- Do append a usage-ledger line with `deflected_below_floor: true` (see `project-health.md` §Efficiency Index) so the deflection is measured.

## Soft edge cases

- **"Just do it" on a below-floor change** — still deflect. The floor is a process rule, not a preference. The developer can edit the file themselves in fewer tokens than the skill would spend confirming.
- **Ambiguous size** (can't tell file/LOC count yet) — ASK once: "How many files / approx LOC?" If the answer is within thresholds and no hard-ASK trigger applies → deflect. If unknown after one ask → treat as **above floor** (safer: run the skill).
- **Hotfix / production incident** — still apply the floor. A one-line prod fix is exactly the case the floor protects. If the incident needs an LLD/ADR, it was never below the floor.

## CI embodiment

`kbas-enforce` mirrors this floor:

- PRs labeled `trivial` or `hotfix` whose diff is within `max_files` / `max_loc` **bypass** the LLD/ADR linkage requirement.
- PRs that **exceed** the floor and lack an `LLD-NNNN` / `ADR-NNNN` link in the description are **blocked**.

Prompt-side deflection and CI-side gate must agree on the same thresholds from `agents.config.yaml.conventions.scope_floor`.
