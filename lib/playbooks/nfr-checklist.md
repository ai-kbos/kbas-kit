# NFR checklist

> Author: Gautam V · Version: 1.0.0
> Generic. Used by `lld`, `adr`, `bedev`, `fedev`, `devops`, `security`, `data`, `reviewer`.

The persona always thinks about NFRs. This file is the structured form of that habit.

## The seven NFRs

| # | NFR | What "good" looks like | Common units |
|---|---|---|---|
| 1 | **Availability** | Stated target met under normal + degraded conditions | % per month / quarter |
| 2 | **Latency** | p50, p95, p99 documented per endpoint / queue / batch | ms |
| 3 | **Throughput / capacity** | Steady-state + peak documented; backpressure designed | RPS / events-per-second / batch-per-hour |
| 4 | **Security** | Authn + authz + input validation + output sanitization + secrets handling + dep posture | qualitative + control list |
| 5 | **Compliance** | Each applicable regime's clauses addressed | regime-specific |
| 6 | **Observability** | Logs + metrics + traces + alerts + dashboards | per-service coverage |
| 7 | **Cost** | Within budget; hot paths efficient; idle resources sized down | $/month |

## Per-NFR checklist

### 1) Availability
- [ ] Target stated (numeric, not "high").
- [ ] SLO documented (or referenced).
- [ ] Failure modes enumerated; each has a mitigation.
- [ ] Single points of failure either eliminated or documented + accepted.
- [ ] Multi-AZ / multi-region posture stated for stateful resources.
- [ ] Health checks (liveness, readiness, startup) defined.
- [ ] Graceful degradation path defined.
- [ ] Backups + RTO/RPO numeric.

### 2) Latency
- [ ] p50 / p95 / p99 stated per endpoint.
- [ ] Caching strategy stated where applicable.
- [ ] N+1 queries audited.
- [ ] Pagination on list endpoints; max page size enforced.
- [ ] External calls have timeouts.
- [ ] Cold-start strategy stated for serverless.
- [ ] Tail-latency mitigation (hedged requests, fallback) where it matters.

### 3) Throughput / capacity
- [ ] Steady-state RPS stated.
- [ ] Peak / steady multiplier stated.
- [ ] Concurrency limits set; not unbounded.
- [ ] Queue depth alarms.
- [ ] Auto-scaling triggers stated.
- [ ] DB connection pool sized to runtime concurrency.
- [ ] Rate limiting on public-facing surfaces.

### 4) Security
- [ ] Authentication on every endpoint (no `auth: NONE` without ADR).
- [ ] Authorization checked per request (not just login).
- [ ] Input validation at every trust boundary.
- [ ] Output sanitization (XSS, log redaction).
- [ ] Secrets in the secret manager, not in code or env.
- [ ] No long-lived static credentials.
- [ ] Dep scan green; SBOM produced.
- [ ] No SQL string interpolation; no shell command interpolation.
- [ ] TLS 1.2+ in transit; encryption at rest for sensitive stores.
- [ ] Audit log for changes to regulated state.

### 5) Compliance
For each regime in `agents.config.yaml.compliance.regimes`:
- [ ] List clauses that apply.
- [ ] Map each clause to a control implemented (or referenced).
- [ ] Document where data flows (and stays) for residency rules.
- [ ] Document retention + deletion for right-to-erasure rules.
- [ ] Document audit access trail for regulator-facing surfaces.

### 6) Observability
- [ ] Structured logs at boundaries (request in, response out, async receive, async emit).
- [ ] Sensitive fields redacted.
- [ ] Metrics: count + latency + error per endpoint / queue / batch.
- [ ] Saturation metric (queue depth, pool usage) where applicable.
- [ ] Trace ID propagated end-to-end.
- [ ] Alerts wired to the project's alert routing.
- [ ] Per-service dashboard exists (or this PR adds it).
- [ ] Runbook entry exists for any new alert.

### 7) Cost
- [ ] Cost impact estimated for this change.
- [ ] No idle/expensive resources left provisioned.
- [ ] Storage tier appropriate (hot/warm/cold/archive).
- [ ] Egress paths considered.
- [ ] If hitting > 10% of monthly budget: cost-review section in the LLD.

## Common defaults (override in `agents.config.yaml.nfr.*`)

| NFR | Conservative default |
|---|---|
| Availability | 99.9% |
| API latency p95 | 300 ms |
| API latency p99 | 1000 ms |
| RTO | 60 min |
| RPO | 15 min |
| Error budget | 0.1% / month |
| TLS | 1.3 |
| Coverage | ≥ 80% on changed lines |

## When the LLD or PR is silent on an NFR

- If the change *cannot* affect that NFR → mark `N/A — reason`.
- If the change *might* affect it but author didn't think about it → ASK.
- Never assume default = OK. Project default is a floor, not a ceiling.
