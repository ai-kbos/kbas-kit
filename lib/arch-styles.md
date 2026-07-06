# Architecture styles — emit matrix

> Author: Gautam V

`aisdlc-synthesize` and `aisdlc-generate` (KB-scaffold phase) consult this matrix to decide which KB artifacts to emit, based on `arch.styles` in `agents.config.yaml`. Multiple styles can be selected; emission is the union.

| KB artifact \\ arch style | ddd_microservices | modular_monolith | layered_monolith | event_driven | frontend_only | library_sdk | data_pipeline |
|---|---|---|---|---|---|---|---|
| `ddd.md` (bounded contexts, ubiquitous language) | ✓ | ✓ | — | ✓ | — | — | — |
| `ms-boundary.md` (service ownership, contracts) | ✓ | — | — | — | — | — | — |
| `module-boundary.md` (module ownership) | — | ✓ | — | — | — | — | — |
| `events.md` (event catalog, schemas, retention) | ✓ | — | — | ✓ | — | — | — |
| `pipelines.md` (DAGs, datasets, SLAs) | — | — | — | — | — | — | ✓ |
| `gaps.md` (anti-pattern backlog) | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `health.md` (risk/quality score) | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `services/<svc>/tech-spec.md` (per-repo) | ✓ | per-module | ✓ | ✓ | ✓ | ✓ | ✓ |
| `infra/landscape.md` | ✓ | ✓ | ✓ | ✓ | ✓ | — | ✓ |
| `frontend/landscape.md` (routes, design system, perf budgets) | per FE service | per FE module | per FE module | — | ✓ | — | — |
| `runbooks/` (alerts, on-call) | ✓ | ✓ | ✓ | ✓ | optional | — | ✓ |

## Role skill emit matrix

Pack groupings (sugar; resolved to roles by `aisdlc-onboard`):

| Pack | Resolves to |
|---|---|
| `dev` | adr, lld, bedev, fedev, fsdev, reviewer, devops, security, data |
| `delivery` | ba, pm, tpm, scrum |
| `quality` | qa, sdet |
| `ops` | sre, devops |
| `arch` | arch, adr |
| `docs` | techwriter |
| `full_sdlc` | union of all above |

| Role skill \\ arch style | ddd_micro | modular_mono | layered_mono | event_driven | frontend_only | library_sdk | data_pipeline |
|---|---|---|---|---|---|---|---|
| `ba` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `pm` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `tpm` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `arch` | ✓ | ✓ | ✓ | ✓ | optional | ✓ | ✓ |
| `adr` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `lld` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `bedev` | ✓ | ✓ | ✓ | ✓ | — | optional | ✓ |
| `fedev` | optional | optional | optional | — | ✓ | — | — |
| `fsdev` | ✓ | ✓ | optional | optional | optional | — | — |
| `data` | ✓ | ✓ | ✓ | ✓ | — | optional | ✓ |
| `devops` | ✓ | ✓ | ✓ | ✓ | ✓ | optional | ✓ |
| `security` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `qa` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `sdet` | ✓ | ✓ | ✓ | ✓ | ✓ | optional | ✓ |
| `sre` | ✓ | ✓ | ✓ | ✓ | optional | — | ✓ |
| `techwriter` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `scrum` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `reviewer` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |

`aisdlc-generate` (role-render phase) filters `skills.roles` against this matrix and warns if the user requested a role that doesn't apply to their arch styles.

## Lighthouse-file precedence (read order for every role skill)

The role skill SKILL.md is rendered with this exact ordered list, filtered by what was emitted:

1. `agents.config.yaml`
2. `<kb>/ddd.md`
3. `<kb>/ms-boundary.md` or `<kb>/module-boundary.md`
4. `<kb>/events.md`
5. `<kb>/gaps.md`
6. `<kb>/health.md` (arch/scrum/reviewer primarily)
7. `<kb>/templates/engineering-standards.md` (dev/reviewer roles — team's actual coding standards)
8. `<kb>/services/<svc>/tech-spec.md`
9. relevant `<kb>/adr/*.md`
10. relevant `<kb>/services/<svc>/lld/*.md`
11. `<kb>/infra/landscape.md` (devops/security/data)
12. `<kb>/frontend/landscape.md` (fedev/fsdev)
