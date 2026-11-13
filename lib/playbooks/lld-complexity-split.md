# LLD complexity split — algorithm (LLD-0002)

> Author: Gautam V
> Read by the `lld` skill before writing any LLD. Determines: single LLD or split into N standalone sibling LLDs.

---

## When to run this

After the ask-log (§2.2) is resolved and before writing the first line of the LLD body.

---

## Step 1 — Gather signals from the ask-log / pre-flight answers

| Signal | How to measure |
|---|---|
| Bounded contexts / services | Count distinct services/contexts in the §2.1 integrations column |
| AC breadth | Sum total acceptance criteria across all stories |
| External integration owners | Count external integrations with a different team/system owner |

---

## Step 2 — Evaluate split signals (any one fires → propose split)

| Signal | Threshold | Fires? |
|---|---|---|
| a. Bounded contexts / services touched | ≥ 3 | Check |
| b. Total ACs across all stories | > 20 | Check |
| c. External integrations with separate owners | ≥ 2 | Check |

If **none** fire → **Single LLD**. All story ids go in §2.1. Proceed.

If the scope table exceeds **12 story rows** without a split signal, flag to the user as a potential split candidate but do not force it.

---

## Step 3 — If split fires: produce decomposition plan (do NOT write LLD yet)

Output to chat:

```
DECOMPOSITION PLAN — [epic name]
Split signal(s): [a/b/c — explain]

| Subdomain | Stories | Services/contexts | Rationale |
|---|---|---|---|
| [name] | [ids] | [list] | [1 sentence] |
| [name] | [ids] | [list] | [1 sentence] |

→ Propose N standalone LLDs: LLD-XXXX (name), LLD-XXXX (name), …

Confirm to proceed, or challenge the split.
```

Rules:
- Suggest 2–4 subdomains; fewer is better.
- Each subdomain must be independently deployable or independently reviewable.
- **ASK the user to confirm before writing any LLD shell.**
- On confirm: allocate LLD ids (bump `counters.json` N times), write each shell at `Draft` status.
- No parent LLD — sibling LLDs reference each other in §2 ("Assumptions verified") and §3 lighthouse list.

---

## Step 4 — If no split: single LLD

- Proceed directly to the LLD body.
- All story ids in §2.1.
- §2.3 decomposition note: "Single LLD — no split signals fired (contexts: N, ACs: N, external owners: N)."

---

## Anti-patterns

- Do not split on story count alone — that produces arbitrarily fine-grained LLDs.
- Do not create a parent/umbrella LLD just to group siblings — one epic per LLD (see `consumer-usage.md §1`).
- Do not split without user confirmation — the AI may misread bounded-context boundaries.
- Do not leave sibling LLDs unlinked — each must cite its siblings in §2/§3.
