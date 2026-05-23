# Pitfalls — Pulumi

> Author: Gautam V · Version: 1.0.0

- **Mixing Pulumi providers without version pinning** in `package.json` / `requirements.txt`.
- **State backend defaults to Pulumi service** — confirm vs S3 / GCS / self-hosted.
- **Outputs not awaited** in async code — race conditions.
- **`pulumi up --yes` in CI without preview review.**
- **Secrets stored as plain config** — use `pulumi config set --secret`.
- **Cross-stack references via `StackReference` without versioning.**
- **Resource renames** treated as updates by Pulumi — explicit `aliases` needed.
- **Side effects in dynamic providers** that aren't idempotent.
- **`Output<T>` unwrapped via `apply` in hot paths** — perf and complexity.
- **Component resources without `parent`** — bad tree, hard to refactor.
- **No `pulumi preview` posted to PR.**
- **Leaking provider credentials** via stack config.
