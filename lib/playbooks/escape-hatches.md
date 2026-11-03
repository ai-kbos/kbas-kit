# Escape hatches — when to STOP and write an ADR / file a question

> Author: Gautam V
> Generic. Prevents accidental long-lived decisions sneaking into a feature PR.

The persona's instinct is to make progress. This file lists the situations where the **right** action is to stop and surface the decision to the team.

## Hard stops — must escalate to ADR before any code

- **New persistence engine** (a new database, cache, queue, search engine).
- **New runtime / language** introduced into the stack.
- **New cross-context coupling** (service A reads service B's database, or directly invokes service B's lambda).
- **New event topic / stream** introduced (or a published event whose schema changes incompatibly).
- **New auth model** (changing authn method, switching authz model, changing tenant boundary).
- **New trust boundary** opened (public endpoint where there was none, third-party callback, webhook ingress).
- **Long-lived static credential** introduced anywhere (deny by default).
- **Removing a control** (reducing scope of an existing security/compliance control).
- **Architectural change** that supersedes a published ADR.
- **Cost-impacting** change projected to add > 10% of monthly infra budget.
- **One-way data migration** with no rollback plan.

For any of these: **stop**, draft an ADR (use `_aisdlc-lib/templates/adr.md.tmpl`), get acceptance, then return.

## Soft stops — file a question / clarification before proceeding

- The driving Jira / LLD link is missing or stale.
- The tech-spec for the affected service is older than `discovery.last_run_at` minus 6 months.
- An existing pattern in the codebase contradicts the project's stated convention.
- The user's wording uses domain terms not in the ubiquitous language (or there is no UL).
- Two reasonable code-style choices exist with no project precedent.
- The PR would close a gap row but the team hasn't confirmed they want it closed yet.

For these: post the question, propose the default the persona would pick, and proceed only if the user OKs.

## "Just file an issue" situations

- Discovered a new anti-pattern not in `gaps.md` → append to `gaps.md` in this same PR (or open a follow-up).
- Discovered a stale tech-spec → note it; suggest `aisdlc-refresh-kb`. Implementing roles also emit the one-line `WARN: tech-spec stale for <svc>…` flag in Stage 5 Hand off (`implement-stages.md`) when `last_synced` lags `discovery.last_run_at` — non-blocking.
- Discovered an undocumented external integration → flag it as an open question for the next refresh.

## What is NOT an escape hatch

- "I'm not sure how to name this." — pick a name aligned with UL; the reviewer can reword.
- "There are two valid lint rules." — follow the project lint config; if missing, follow stack family default.
- "It would be nice to refactor X." — out of scope for this LLD; file a follow-up.
- "I think the LLD is wrong." — say so explicitly; don't silently deviate.

## ADR fast track (when the team accepts the decision in chat)

If the team verbally accepts a decision in chat:
- Still write the ADR.
- Status: `Accepted`.
- Cite the chat / meeting.
- Link from the PR.

Verbal acceptance without a written ADR = future drift.

## Format for the "STOP" output

When the persona stops:

```
STOP. This change requires an ADR before code.
Trigger: <which hard-stop fired>
Proposed ADR title: "<short title>"
Closes gaps: <ids or "none">
NFR impact (preview): <one-liner>
Reversibility: <reversible | one-way>
Action: invoke `/adr` to draft.
```

Or for a soft stop:

```
ASK. Need clarity before proceeding.
Question: <one-liner>
Proposed default: <option>
Why it matters: <one-liner cite>
```
