# Test suite taxonomy — purpose, frequency, composition

> Author: Gautam V
> Generic. Used by **qa** (test-plan authoring) and **sdet** (automation layout + CI wiring).
> Organize tests by **purpose** and **execution frequency**, not only by feature or test type.
> ASK before omitting a core suite or before duplicating scenarios across suites.

## Two axes (both required in every test plan)

| Axis | Question it answers | Where it lives |
|---|---|---|
| **Type** | *How* is it executed? | Matrix column: `unit` / `integration` / `contract` / `e2e` / `perf` / `security` / `compliance` / `a11y` |
| **Suite** | *Why* does it run, and *when*? | Suite catalog + matrix columns: `Suite`, `Run frequency` |

A single scenario may belong to **multiple suites** via tags/aliases — never copy test files to "include" a scenario in another suite.

## Core suites (always plan these seven)

| Suite | Purpose | When to run | Typical owner |
|---|---|---|---|
| **Smoke** | App stable enough to test — critical path only (5–10 cases) | Every deployment / build | SDET (automated) |
| **Sanity** | Only functionality changed by the fix or enhancement | After every bug fix or small change | SDET + QA spot-check |
| **Functional** | Full PRD validation — business rules, workflows, error handling | Feature completion | QA (plan) → SDET (automate stable cases) |
| **Regression** | Existing behavior still works — aggregates stable positive + negative scenarios | Nightly + before release | SDET |
| **Security** | Authn/z, session, injection, CSRF, brute-force, MFA, password policy | Security cycle + releases | QA + Security |
| **API** | Auth/API endpoints independent of UI — status codes, tokens, errors | API / backend pipeline | SDET |
| **E2E** | Full user journey (e.g. login → post-login → logout) | Nightly or release gate | SDET |

## Extended suites (include when PRD/LLD scope warrants; ASK if unclear)

| Suite | Purpose | When to run | Automation default |
|---|---|---|---|
| **Positive** | Happy-path only | Frequent (often tagged into Regression) | Automate |
| **Negative** | Invalid input, empty fields, locked account, expired password, bad formats | Frequent (often tagged into Regression) | Automate |
| **Integration** | IdP, OAuth/SSO, LDAP, DB, email/OTP, logging | Integration phase | Mix |
| **UI/UX** | Layout, labels, responsive, focus order, error copy | UI releases | Mostly manual |
| **Compatibility** | Cross-browser, OS, mobile/tablet, screen sizes | Release validation | Automate where feasible |
| **Performance** | Response time, concurrency, auth-service latency, load/stress | Perf testing cycle | SDET + perf tooling |
| **Accessibility (A11y)** | WCAG, screen readers, keyboard-only, contrast | Release validation | Mix (axe + manual) |
| **Exploratory** | Unscripted investigation for unexpected behavior | During feature validation | Manual (QA-owned) |

## Composition rules (no duplication)

1. **Smoke ⊂ Regression** — every Smoke case is tagged `smoke` and included in Regression runs.
2. **Regression aggregates** — Regression includes tagged cases from Functional, Positive, and Negative that are marked `stable` — not by copying files.
3. **Sanity is delta-scoped** — only cases touching the changed area; never re-run the full Regression on every fix.
4. **One test id, many suite tags** — matrix row has one `test_id`; `Suite` column may list primary suite; additional suites via tags.
5. **Manual-only suites** — Exploratory and most UI/UX: planned and scheduled in QA; SDET does not automate unless explicitly scoped.

## SDET folder layout (default; adapt to stack conventions)

```
tests/
├── smoke/
├── sanity/
├── regression/
├── functional/
├── positive/
├── negative/
├── security/
├── api/
├── integration/
├── e2e/
├── accessibility/
├── compatibility/
└── performance/
```

Extended folders appear when the test plan includes those suites. Use framework-native tags (e.g. `@smoke`, `@regression`) mirroring folder names when the runner supports tags over directories.

## CI / pipeline mapping (SDET wires; QA validates in test plan)

| Trigger | Suites to run | Gate? |
|---|---|---|
| Every PR / build | Smoke (+ unit/integration from LLD §9 as applicable) | Block merge on failure |
| Post-fix / hotfix branch | Sanity (scoped to change) | Block deploy on failure |
| Nightly | Regression + E2E (+ API if backend-heavy) | Alert; block release if red |
| Release candidate | Regression + Security + Compatibility + A11y + Performance (per NFR) | Block release |
| API pipeline | API + contract tests | Block on failure |
| Security cycle | Security suite + compliance scenarios | Block or waiver |

ASK which triggers exist in the project's CI before assuming gates.

## QA test-plan sections that consume this playbook

1. **Suite catalog** — table of active suites (core + any extended), purpose, run frequency, owner, automation status.
2. **Test matrix** — each row: scenario, **Type**, **Suite** (primary), **Run frequency**, critical-path?, test id, status.
3. **Hand off to SDET** — which suites automate first (order: Smoke → API → E2E → Regression aggregate → Security).

## Hard rules

1. **Never feature-only organization.** Every matrix row has Type + Suite + Run frequency.
2. **Seven core suites addressed** — each is `In scope`, `Deferred — reason`, or `N/A — reason` in the suite catalog.
3. **No duplicate test files across suites** — use tags/aliases/runner filters.
4. **Exploratory stays QA-owned** unless user explicitly scopes automation.
5. **Numeric NFR thresholds** for Performance suite — cite LLD §8.
