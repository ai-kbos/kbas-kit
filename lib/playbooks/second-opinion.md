# Second opinion — opt-in cross-model check on hard-blocks

> Author: Gautam V
> Generic. Used by the `reviewer` role when `agents.config.yaml.conventions.second_opinion.enabled` is true. Bounds token cost by triggering only on configured severities (default: S1 / hard-block).

## Purpose

When the reviewer is about to **Block** (or emit an S1 finding), optionally ask a second model / pass for a short independent check of that finding only — not a full re-review of the PR.

## Non-goals

- Not a full dual-review on every PR (that would roughly double review tokens).
- Not a way to rubber-stamp: the second opinion **cannot silently downgrade** a hard block.
- No new artifact file. Outcome is one line in the PR review checklist / verdict notes.

## Preconditions

1. `conventions.second_opinion.enabled: true`
2. At least one finding meets `conventions.second_opinion.trigger_severity` (`S1` default, or `S1_S2`)
3. The primary review has already produced a draft verdict with cited evidence

If disabled or no matching findings → skip entirely.

## Protocol

1. For each triggering finding, prepare a **minimal packet**: rule cited, file:line, 10–30 lines of surrounding diff, why it is a hard block.
2. Ask the second model (or a fresh pass with a different model if the host supports it): "Does this finding hold? Reply CONFIRM / DISPUTE + one sentence."
3. Reconcile:

| Second opinion | Action |
|---|---|
| CONFIRM | Keep the block; note `second-opinion: confirm` |
| DISPUTE | **Do not auto-clear the block.** Downgrade only if the primary reviewer re-checks and agrees; otherwise keep Block and note the dispute for the human |
| Unclear / tool unavailable | Proceed with primary verdict; note `second-opinion: skipped` |

## Recording

Add one line under the review output Notes (or PR checklist):

```
second-opinion: <confirm|dispute|skipped> — <finding id or rule> — <one sentence>
```

No separate file. No gap row unless the dispute surfaces a real process issue the team wants tracked.

## Hard rules

1. **Severity-gated.** Default S1 only; never run on nits/suggestions.
2. **Cannot silently downgrade.** Dispute requires human/primary re-check.
3. **Minimal packet.** Do not resend the whole PR to the second model.
4. **One line of record.** Token-cheap audit trail.
5. **Off by default.** Enable only when the team accepts the extra cost on hard blocks.

## See also

- `reviewer` hard blocks / verdict format
- `artifact-quality.md` — severity dimensions
- `agents.config.yaml.conventions.second_opinion`
