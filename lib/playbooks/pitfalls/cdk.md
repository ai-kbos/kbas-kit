# Pitfalls — AWS CDK / SST

> Author: Gautam V · Version: 1.0.0

- **L1 constructs everywhere** when L2 / L3 would do.
- **`new Stack(...)` without explicit env** — defaults to ambient AWS profile.
- **`removalPolicy` defaults** that drop data on stack delete (e.g., RDS).
- **Asset bundling not deterministic** — Docker bundling without pinned image.
- **Lambda construct importing your service code** at synth time — slow synth.
- **Cross-stack references via `Fn.importValue`** — coupling and rollout pain.
- **Shared role across many lambdas** — least-privilege violation.
- **`bundling.minify = false` in prod**.
- **Synth produces `cdk.out/` checked into git.**
- **No `cdk diff` posted to PR.**
- **`cdk deploy --hotswap` in prod paths.**
- **Implicit dependencies** between resources without `node.addDependency`.
- **Tags applied at the resource level rather than via `Aspects`.**
