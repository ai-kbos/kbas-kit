# Pitfalls — Node.js + TypeScript

> Author: Gautam V · Version: 1.0.0
> Read by `bedev`, `fsdev`, `reviewer`, `security`, `data` when the BE family resolves to node-ts.

## Concurrency / async

- **Unhandled promise rejections** — every async path has a try/catch or is awaited; never `void promise()` for fire-and-forget without explicit logging.
- **Don't `await` inside loops** when calls are independent; use `Promise.all` (with concurrency cap when N is unbounded).
- **`Promise.all` with N=∞** is a footgun; use `p-limit` / batched `for-await-of`.
- **`async/await` + `forEach`** silently drops awaits; use `for…of` with `await`.
- **`process.nextTick` / `setImmediate`** abuse hides backpressure; prefer queue libraries.
- **Top-level await** in CommonJS will explode; ESM only.

## TypeScript

- **`any` is a smell.** If unavoidable, gate with `// eslint-disable-next-line` + a one-line reason.
- **`as unknown as T` casts** hide design flaws; refactor or open an issue.
- **`Object.assign` / spread** can erase types; prefer typed merges.
- **`@ts-ignore` / `@ts-expect-error` without comment** is forbidden.
- **Strictness is per-project**; don't relax `tsconfig.json` to make a PR pass.
- **`enum` overuse** — prefer `as const` + union types; classic enums emit runtime artifacts.
- **`null` vs `undefined`** — pick one for absence; document.
- **DTO types ≠ DB row types** — keep them in separate type modules.

## HTTP / API

- **No request/response validation** at the boundary — every endpoint validates inputs (Zod / class-validator / joi / ajv); responses serialized through a typed shape.
- **Implicit 200** when the operation didn't fully succeed (e.g., partial writes returning 200 OK).
- **No request size limits** (default Express body parser is 100KB; many proxies allow much more).
- **Logging the entire request body** (capture-everything middleware leaks tokens / PII).
- **Inconsistent error shapes** across endpoints; centralize.
- **Error stack traces in production responses.**

## Logging / observability

- **`console.log`** in production code; use a structured logger (pino / winston / bunyan).
- **PII / secrets in logs** — explicit redaction list at the logger level, not "we'll be careful."
- **Logger created per request without context** — pass a child logger with `traceId` / `userId` (redacted).
- **Synchronous file logging** — never; ship to a transport.

## Errors

- **Catch + swallow** — `catch (e) {}` is forbidden.
- **`throw "string"`** — always throw `Error` (or subclass).
- **No discriminated error union** — make domain errors explicit (e.g., `class NotFoundError extends DomainError {}`).
- **Returning `null` for "not found" *and* errors** — distinguish.

## Dependencies

- **`require()` in TS code** — use ESM `import`.
- **Shipping `devDependencies` to prod** (mismatched `prune --production` flow).
- **`npm install <floating>`** — no semver caret in lock; pin or use `yarn`/`pnpm` lock.
- **Native modules** without a CI build for the deploy arch (Lambda x86 vs ARM, Alpine vs Debian).
- **Audit advisories ignored** — every advisory has either a fix PR or a documented exception.

## Crypto / security

- **`Math.random()` for tokens** — use `crypto.randomBytes` / `randomUUID`.
- **String concatenation in SQL** — parameterize (`$1, $2` for `pg`; positional for `mysql2`/`sqlite3`).
- **`exec` / `spawn` with shell + interpolated input** — pass argv arrays.
- **`require()` from a user-controlled path.**
- **JWT verified with HS256 + secret pulled from a public env** — pull from secret manager; consider RS256 / asymmetric.

## DB / pool

- **Pool not bounded** — sets a hard concurrency limit per Lambda / per process.
- **Long transactions** — kept open across awaits to external services.
- **Reading rows then deleting them in two trips** instead of `DELETE … RETURNING`.
- **Cursor leaks** — `for await` over a query result without closing on early break.
- **`SELECT *`** in production code paths.

## AWS Lambda specifics

- **Cold-start globals.** Heavy initialization at import time = every cold start pays for it. Lazy-init.
- **Connection per invocation** to RDS — kills the DB. Use connection pooling outside the handler with a small pool.
- **Sending events / metrics in fire-and-forget** without `context.callbackWaitsForEmptyEventLoop = false` understanding.
- **Logging the whole `event`** for an authorizer / API GW event — leaks tokens.
- **Using `event.body` as JSON without parsing** when API GW v2 is in use.
- **No timeout strategy on outbound HTTP** — pair `axios-retry` (or fetch+AbortController) with explicit timeouts.

## Testing

- **`jest.fn()` mocks that don't reset** between tests — `clearMocks: true` in config or per-test reset.
- **Mocking everything** — integration coverage drops to zero.
- **Snapshot tests** as a substitute for assertions on important fields.
- **Time-dependent tests** without `jest.useFakeTimers()` / `vi.useFakeTimers()`.
- **Network in unit tests.** Stub at the boundary.
- **Coverage ignored on critical files** via `/* istanbul ignore */` without a comment.

## Builds (esbuild / tsc / webpack / vite)

- **Bundle target older than runtime** — wastes polyfill code.
- **`sourcemap: false` in prod** — losing stack-trace fidelity. Ship sourcemaps to error tracker, not to clients.
- **`external: '*'`** without sizing the impact on startup time.
- **Minification disabled** for "easier debugging" in production.

## ESM / CJS interop

- **Mixing `require` and `import` in the same package.**
- **`.cjs` / `.mjs` extension required by Node** but missing.
- **`__dirname` in ESM** — use `import.meta.url`.

## Useful default scripts

```jsonc
{
  "scripts": {
    "lint": "eslint . --max-warnings=0",
    "format": "prettier --check .",
    "type": "tsc --noEmit",
    "test": "jest --coverage",
    "audit": "yarn npm audit --severity high"
  }
}
```
