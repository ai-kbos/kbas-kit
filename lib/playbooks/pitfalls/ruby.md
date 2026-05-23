# Pitfalls — Ruby / Rails

> Author: Gautam V · Version: 1.0.0

- **`bundle install` without `--frozen`** in CI.
- **`Gemfile.lock` not committed.**
- **Monkey-patching core classes** in app code.
- **`ActiveRecord` N+1** — use `includes`; bullet gem in dev.
- **`update_columns` skipping callbacks** without intent.
- **`rescue` without class — catches all.**
- **`puts`** instead of `Rails.logger`.
- **Strong params bypass via `params.permit!`.**
- **`secret_key_base` in repo.**
- **Sidekiq jobs not idempotent**; `retry: true` default = replays.
- **`sleep` in jobs** instead of scheduling.
- **DB pool size mismatched with thread count**.
- **`config.eager_load = false` in production.**
