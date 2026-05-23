# Pitfalls — .NET (C# / ASP.NET Core)

> Author: Gautam V · Version: 1.0.0

## Async

- **`async void`** outside event handlers.
- **`.Result` / `.Wait()`** inside async paths — deadlocks under sync context.
- **`Task.Run` for I/O** — wastes a thread.
- **`ConfigureAwait(false)` missing** in library code.
- **Cancellation not propagated** — every async accepts `CancellationToken`.

## DI

- **Captive dependencies** — singleton consuming scoped service.
- **`IServiceProvider.GetService<T>()` in business code** — service locator anti-pattern.
- **`HttpClient` instantiated per request** — use `IHttpClientFactory`.

## EF Core

- **`AsNoTracking` missing** on read-only queries.
- **N+1 from missing `Include`.**
- **`SaveChanges` in a loop.**
- **Migrations checked in conflicting** — single source of truth via `dotnet ef migrations`.

## Logging / observability

- **`Console.WriteLine`** in services — use `ILogger<T>`.
- **String interpolation in log calls** — use template strings (`logger.LogInformation("x={X}", x)`).
- **No `Activity` / OpenTelemetry** instrumentation on outbound calls.

## Security

- **`HttpClientHandler.ServerCertificateCustomValidationCallback => true`** — disables TLS validation.
- **Cookies without `HttpOnly` / `Secure` / `SameSite`.**
- **`AllowAnonymous` on endpoints that should require auth.**
- **Hardcoded connection strings.**

## Testing

- **`Moq` over-stubbing** — prefer integration tests with `WebApplicationFactory`.
- **Test parallelism + shared DB** — use Respawn / Testcontainers.
