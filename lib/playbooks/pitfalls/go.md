# Pitfalls — Go

> Author: Gautam V · Version: 1.0.0

## Errors

- **Ignoring `err`** with `_ =` — every `_ = f()` needs a comment justifying it.
- **`fmt.Errorf` without `%w`** — wrap errors so callers can `errors.Is` / `errors.As`.
- **Returning `error` and a non-zero value** that callers might use anyway.
- **Sentinel errors in libraries** — prefer error types when context matters.

## Concurrency

- **Goroutine leaks** — every spawned goroutine has a clear exit path; use `context.Context`.
- **Channels without buffer + missing receiver** — deadlocks.
- **`sync.WaitGroup` without deferred `Done`** — hangs on panic.
- **Maps under concurrent access** — protect with mutex or use `sync.Map`.
- **Unbounded goroutines per request** — use a worker pool with `errgroup` / `semaphore`.

## Context

- **Functions that take `ctx` but don't honor it** — pass through to every blocking call.
- **`context.Background()` deep in the stack** — propagate the caller's context.
- **Missing deadline on outbound HTTP / DB.**
- **Storing structs in context** — only request-scoped values; not deps.

## HTTP

- **Default `http.Client`** has no timeout; configure transport + timeouts.
- **`net/http` without `http.MaxBytesReader`** — request bombs.
- **`json.Decoder` from request body** without `DisallowUnknownFields()`.
- **Returning errors as plain strings.**
- **Handlers that don't write a response on error** — use middleware with structured error envelopes.

## Modules / dependencies

- **`go get` floats** — pin via `go.mod`.
- **`replace` left in `go.mod` after merge.**
- **Vendored `vendor/`** with stale content — either commit or use `GOFLAGS=-mod=mod` consistently.

## Testing

- **`t.Parallel()` with shared state.**
- **Table tests where each row's name isn't set** — bad failure messages.
- **Mocking everything via interfaces** — over-engineering; prefer real impls + small fakes.
- **`time.Now()` used directly** — inject a clock.

## Performance

- **Allocations in hot paths** — use `sync.Pool` for short-lived buffers; profile first.
- **`fmt.Sprintf` in hot paths** when `strconv` would do.
- **`append` without preallocation** when length is known.

## Logging

- **Logging via `log.Println`** — use a structured logger (zap / zerolog / slog).
- **Logging context.Context** — never; log the values you want.

## Build / release

- **`CGO_ENABLED=1` by default** when the binary needs to be portable.
- **Stripping symbols without keeping a symbol file** for crash analysis.
