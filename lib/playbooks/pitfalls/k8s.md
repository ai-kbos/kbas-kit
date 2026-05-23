# Pitfalls — Kubernetes / Helm / Argo

> Author: Gautam V · Version: 1.0.0

## Workloads

- **No resource requests/limits** — node noisy neighbors.
- **Limits == requests for memory** without thinking — OOMKills under spike.
- **`latest` image tag** — non-reproducible rollouts.
- **No liveness / readiness / startup probes** — bad rollouts go unnoticed.
- **Default service account** with cluster-admin in dev clusters.
- **`hostNetwork: true`** — escapes the namespace boundary.
- **`runAsRoot`** without need.
- **No `securityContext`.**
- **No `PodDisruptionBudget`** for critical services.

## Networking

- **`type: LoadBalancer` per service** instead of an ingress controller.
- **Cluster-internal traffic over the public LB.**
- **NetworkPolicies missing** — flat namespace.
- **`hostPort` collisions.**

## Storage

- **`emptyDir` for state.**
- **PVCs without `storageClassName`** — defaults vary.
- **No backup of stateful workloads.**

## Helm

- **Templates that produce different YAML across renders** — non-deterministic.
- **`tpl` in values misused** — confusing precedence.
- **`helm install --force` patterns** in CI.
- **No `helm test`.**
- **Values overrides chained without source of truth.**

## Argo / GitOps

- **`SyncPolicy: automated` without `selfHeal` review.**
- **Apps applying across clusters by accident** — pin destination.
- **`ApplicationSet` generators** producing apps that drift between clusters.

## Secrets

- **Plain `Secret` objects committed.**
- **No external-secrets controller** when secrets must come from a manager.
- **`stringData` with no rotation policy.**

## CI

- **Manifests applied without `kubeval` / `kubeconform` / `polaris`.**
- **No `kubectl diff` posted on PR.**
