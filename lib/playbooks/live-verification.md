# Live verification — opt-in exploratory pass for QA

> Author: Gautam V
> Generic. Used by the `qa` role when `agents.config.yaml.conventions.live_verification.enabled` is true. Complements the written `TP-NNNN` test plan — it does **not** replace it, and it does **not** invent a new artifact type.

## Purpose

An optional, human-gated pass that exercises a **non-prod** environment with a project-configured tool (browser MCP, API runner, etc.) and folds evidence into the existing test plan.

## Non-goals

- aisdlc is **not** an execution engine. This playbook is a contract for when/how a configured tool may be invoked — not a bundled browser runtime.
- No silent prod runs. Prod requires an explicit per-run user override naming the env.
- No new numbered artifact. Findings append to `TP-NNNN` (Evidence / Exploratory notes section).
- Off by default. Enable only when the team has wired a tool and accepts the token cost.

## Preconditions

All must hold:

1. `conventions.live_verification.enabled: true`
2. `conventions.live_verification.tool` is set (MCP tool id or command name the host can invoke)
3. A `TP-NNNN` exists (or is being authored in this same run) for the feature under test
4. Target env resolves to `conventions.live_verification.target_env` (default `non_prod`) **or** the user explicitly overrides with a named env

If any precondition fails → skip this stage; continue with the written plan only. Do not invent a tool name.

## When to run (in the QA workflow)

After **Produce**, before **Hand off**:

1. ASK: "Run live verification against `<env>` with `<tool>`? (y/n)" — default n if the user is silent.
2. On yes: invoke only the configured tool; capture evidence.
3. Append findings to the TP doc.
4. Proceed to Hand off.

## Evidence to capture

| Kind | Where it lands |
|---|---|
| Pass/fail per exercised scenario | TP test matrix status column / notes |
| Screenshot or HAR / log path | TP `## Live verification evidence` (paths only; do not paste secrets) |
| Network / console errors | Same section, one bullet each |
| Env + tool + timestamp | Frontmatter or evidence header |

Keep evidence **paths and summaries** — not full dumps. Token budget: prefer ≤ 20 lines of new TP content per run.

## STOP / ASK triggers

- Tool not configured → skip; note `Live verification: skipped — tool unset`.
- User asks for **prod** → ASK for override phrase `CONFIRM live verify in prod` (same spirit as `destructive-ops-guardrail.md`).
- Tool returns secrets / session tokens in output → redact before writing to TP; flag in Hand off.
- Findings contradict LLD acceptance criteria → mark matrix rows Fail; do not silently waive.

## Hard rules

1. **Opt-in only.** Never run when `enabled: false`.
2. **Non-prod default.** Prod needs explicit confirm.
3. **Fold into `TP-NNNN`.** No `LV-NNNN` or parallel artifact.
4. **Config drives the tool name.** Do not hardcode a vendor MCP.
5. **Human confirms before invoke.** One y/n ASK; then proceed or skip.

## See also

- `qa` role workflow
- `test-suite-taxonomy.md` — Exploratory suite mapping
- `destructive-ops-guardrail.md` — confirm phrase for prod override
- `agents.config.yaml.conventions.live_verification`
