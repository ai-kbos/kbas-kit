<!-- aisdlc partial: rendered into the {{destructive_ops_guardrail}} placeholder of acting role skills. -->
<!-- Controlled by agents.config.yaml.conventions.destructive_ops_guardrail.enabled. -->
<!-- enabled=false → emit nothing (placeholder resolves to empty string). -->
<!-- enabled=true  → emit the block below. -->

## Destructive-ops guardrail

Full contract: `{{lib_path}}/playbooks/destructive-ops-guardrail.md`.

Before emitting or running a destructive command (`rm -rf`, `DROP TABLE`, `terraform destroy`, force-push to protected branch, `kubectl delete namespace`, multi-step migration down, prod credential rotation, …): **STOP**, render the STOP block, and require an explicit `CONFIRM <resource> in <env>` phrase — plain `y` / `go` is rejected.
