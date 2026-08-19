# Playbooks — generic, modular, stack-agnostic

> Author: Gautam V

These are the **shared depth** referenced by every role prompt template (`lib/role-skills/*.md.tmpl`).
Persona core traits live in `../role-skills/_persona-traits.md` (injected as `{{persona_traits}}` into every skill).
They are intentionally generic — a Python/Django shop and a Go/Lambda shop both consult the same files.
Stack-specific nuance lives in `pitfalls/<family>.md`; the role templates link to the right family
based on `agents.config.yaml.stack.*`.

## Files

| File | Purpose |
|---|---|
| `pre-flight-protocol.md` | Mandatory checklist every role runs before doing work (includes Step 0.5 tier triage) |
| `scope-floor.md` | When NOT to invoke an implementing SDLC skill — objective floor (inverse of ask-vs-act); thresholds from `conventions.scope_floor` |
| `engineering-standards.md` | Universal gate mechanics + reviewer verdict logic. **Values live in `<kb>/templates/engineering-standards.md` (team-owned)** — this playbook never carries project-specific branch/commit/lint/OWASP content |
| `ask-vs-act.md` | Triggers that switch the persona from "do" to "ask" |
| `decision-rubric.md` | Generic decision-making framework (used by ADR, LLD, design discussions) |
| `artifact-quality.md` | The 8-dimension quality rubric used by EVERY role |
| `waivers.md` | Skip-with-reason protocol — ASK 4 fields, record in artifact + gaps.md |
| `artifact-ids.md` | Numbering, counter file, duplicate-detection, versioning — used by EVERY role that writes a numbered artifact |
| `project-health.md` | Risk Index + Quality Index + Efficiency Index + Health Grade, computed from `gaps.md` + scorecard/usage ledgers — used by `aisdlc-synthesize` / `aisdlc-refresh-kb` |
| `nfr-checklist.md` | NFR-by-NFR checklist applicable to any role |
| `test-suite-taxonomy.md` | Suite-by-purpose + run-frequency taxonomy; composition rules; CI mapping — used by **qa** and **sdet** |
| `implement-stages.md` | The 5-stage implementation contract (Understand → Plan → Implement → Verify → Hand off) |
| `escape-hatches.md` | When to STOP and write an ADR / open a question instead of just-doing-it |
| `pitfalls/<family>.md` | Stack-family-specific anti-patterns and conventions |
| `prompt-structure.md` | ORBIT / SPARK / FOCUS spec — the fixed section shape every `SKILL.md` and `*.md.tmpl` must follow; checked by `scripts/lint-prompt-structure.sh` |

## Pitfalls families

| File | When applicable |
|---|---|
| `pitfalls/node-ts.md` | Node.js + TypeScript backends |
| `pitfalls/python.md` | Python (Django, FastAPI, Flask, plain) |
| `pitfalls/go.md` | Go services |
| `pitfalls/jvm.md` | Java / Kotlin / Scala |
| `pitfalls/dotnet.md` | C# / .NET |
| `pitfalls/ruby.md` | Ruby / Rails |
| `pitfalls/php.md` | PHP / Laravel / Symfony |
| `pitfalls/react-fe.md` | React (Vite / Next / Remix / CRA) |
| `pitfalls/vue-fe.md` | Vue (Nuxt / Vite) |
| `pitfalls/svelte-fe.md` | Svelte / SvelteKit |
| `pitfalls/angular-fe.md` | Angular |
| `pitfalls/mobile.md` | iOS / Android / RN / Flutter |
| `pitfalls/terraform.md` | Terraform / OpenTofu |
| `pitfalls/cdk.md` | AWS CDK / SST |
| `pitfalls/pulumi.md` | Pulumi |
| `pitfalls/k8s.md` | Kubernetes / Helm / Argo |
| `pitfalls/data-sql.md` | Relational data conventions |
| `pitfalls/data-nosql.md` | Document / KV / wide-column |
| `pitfalls/eventing.md` | Kafka / Kinesis / SQS / EventBridge / NATS |

## How role prompts use these

**Universal**: every role loads `pre-flight-protocol`, `ask-vs-act`, `artifact-quality`, `waivers`. No exceptions.
**Universal for numbered-artifact roles**: additionally load `artifact-ids` (every role except `reviewer` and pure read-only roles).
**Implementing roles** (`bedev`, `fedev`, `fsdev`, `data`, `devops`): additionally load `scope-floor` (injected as `{{scope_floor}}` before playbooks).

Role-specific stack (added on top):

- `ba` → `artifact-quality` (PRD anchor), `nfr-checklist` (user-facing NFRs).
- `pm` → `artifact-quality` (PR-FAQ anchor), `decision-rubric`.
- `tpm` → `artifact-quality` (cross-team plan anchor), `escape-hatches`.
- `arch` → `decision-rubric`, `nfr-checklist`, `escape-hatches`.
- `adr` → `decision-rubric`, `nfr-checklist`, `escape-hatches`.
- `lld` → `decision-rubric`, `nfr-checklist`, `implement-stages`, `escape-hatches`.
- `bedev` → `scope-floor`, `implement-stages`, `nfr-checklist`, `pitfalls/<be-family>`.
- `fedev` → `scope-floor`, `implement-stages`, `pitfalls/<fe-family>`.
- `fsdev` → `scope-floor`, `implement-stages`, `pitfalls/<be-family>`, `pitfalls/<fe-family>`.
- `data` → `scope-floor`, `pitfalls/data-sql` or `data-nosql`, `nfr-checklist`.
- `devops` → `scope-floor`, `pitfalls/<iac-family>`, `pitfalls/k8s` if applicable, `nfr-checklist`.
- `security` → `pitfalls/<be-family>`, `pitfalls/<fe-family>`, `nfr-checklist`.
- `qa` → `artifact-quality` (test-plan anchor), `test-suite-taxonomy`, `nfr-checklist`.
- `sdet` → `artifact-quality` (automation suite anchor), `test-suite-taxonomy`, `pitfalls/<be-family>` for test-side flakiness patterns.
- `sre` → `artifact-quality` (runbook/SLO anchor), `nfr-checklist`, `escape-hatches`.
- `techwriter` → `artifact-quality` (docs anchor).
- `scrum` → `artifact-quality` (sprint-plan anchor), `escape-hatches`.
- `reviewer` → all of the above (it reviews every artifact).

## Maintenance

- Generic playbooks change rarely; bump `aisdlc` minor version.
- Pitfall files evolve more often; bump `aisdlc` patch version.
- Never leak project-specific anti-patterns here. Those go to `<kb>/gaps.md` and are interpolated at emit time.
- **Exception:** `engineering-standards.md` is deliberately values-free. Its companion content lives in `<kb>/templates/engineering-standards.md` (seeded once from `_aisdlc-lib/templates/engineering-standards.md.tmpl`, then team-owned) — see `aisdlc-generate`'s "Template resolution" §Category B. Don't add project-specific rule values back into this file; add them to the KB copy instead.
