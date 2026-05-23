# Pitfalls — PHP (Laravel / Symfony / plain)

> Author: Gautam V · Version: 1.0.0

- **`composer.lock` not committed.**
- **`error_reporting(0)`** in production paths.
- **`mysqli_query` with concatenated input** — use prepared statements / Eloquent / Doctrine.
- **Eloquent N+1** — use `with()`.
- **Mass-assignment without `$fillable` / `$guarded`.**
- **`env()` calls outside config** — undefined when config is cached.
- **`storage/` writable as world-writable.**
- **`.env` committed.**
- **`session.cookie_httponly = 0`.**
- **PHP-FPM workers tuned blindly.**
- **No `opcache.enable=1` in prod.**
- **Symfony controllers with business logic** — extract services.
- **Doctrine entities serialized to JSON directly** — leak.
- **Queue jobs without idempotency.**
