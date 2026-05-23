# Pitfalls — Python (Django / FastAPI / Flask / plain)

> Author: Gautam V · Version: 1.0.0
> Read by `bedev`, `data`, `reviewer`, `security` when BE family resolves to python.

## Project hygiene

- **`requirements.txt` only**, no lock file — use `pip-tools` / `uv` / `poetry` to produce a lock.
- **Running CI without `pip install --require-hashes`** when supply-chain matters.
- **Virtualenv per project** — never install runtime deps system-wide.
- **`__init__.py` chaos** — namespace packages without intent.
- **Implicit relative imports** — use absolute imports.

## Typing

- **No `mypy` / `pyright`** — at least one in CI.
- **`Any` returns** from public APIs.
- **`# type: ignore` without a reason comment.**
- **`Optional[X]` everywhere** — ask whether the absence is real.
- **Dataclasses without `slots=True` / `frozen=True`** when they should be either.
- **Pydantic v1 vs v2 mixed** in one codebase.

## Concurrency / async

- **Mixing sync and async** in the same call path without an `asgiref.sync_to_async` / `asyncio.to_thread` wrapper.
- **Blocking I/O inside an async handler** — kills the event loop.
- **`asyncio.gather` without `return_exceptions=True`** — one failure cancels everyone else; whether that's right depends on intent.
- **GIL surprises** — CPU-bound work in threads doesn't parallelize; use `multiprocessing` / native code.

## HTTP / API

- **FastAPI without response models** — use `response_model=` on every endpoint.
- **Django views without `@require_http_methods`** — accidental methods.
- **DRF serializers used to validate AND serialize** without splitting input/output schemas.
- **CSRF disabled "because we have a SPA"** — token-bind cookies properly instead.
- **Returning Django ORM objects directly from a view** — N+1 and serialization surprises.

## ORM / DB

- **N+1 in Django** — use `select_related` / `prefetch_related` and write the test that proves it.
- **`auto_now_add=True` + `auto_now=True`** without thinking about migrations and time zones.
- **`USE_TZ = False`** in modern Django — should be `True`.
- **`raw()` SQL** without parameterization.
- **Migrations edited after merge** — never; create a new migration.
- **Long transactions** in views holding DB locks.

## Logging / observability

- **`print()`** in production code.
- **Logger configured at import time** in libraries (interferes with app config).
- **f-string log messages** — `logger.info(f"x={x}")` vs `logger.info("x=%s", x)`; the second lazy-formats.
- **Logging the whole request** in middleware — PII / token leaks.

## Security

- **`pickle`** on untrusted input — RCE.
- **`yaml.load`** without `SafeLoader`.
- **`subprocess` with `shell=True` + interpolated input.**
- **`eval` / `exec` on input.**
- **Django `DEBUG=True`** in production.
- **Hardcoded `SECRET_KEY` / DB password** in settings.

## Testing

- **`pytest` with random test order** but no `pytest-randomly` — flakes hide.
- **`mock.patch` of the wrong path** (mock where it's looked up, not where it's defined).
- **Database tests using the real DB** without isolation; use transactional fixtures.
- **Time-dependent tests** without `freezegun` / `pytest-freezer`.
- **HTTP in unit tests** — stub at `requests`/`httpx` level; use `responses` / `respx`.

## Packaging

- **`setup.py` only** — modern projects use `pyproject.toml`.
- **Mixing `setuptools` and `poetry` build backends** in one repo.
- **Missing `python_requires`** — wheels resolve incorrectly across runtimes.

## Async frameworks (FastAPI / Starlette / Sanic / aiohttp)

- **`Depends` for things that should be middleware** (e.g., metrics).
- **Mixing sync DB drivers with async handlers** — wrap in `run_in_threadpool` or use async drivers.
- **CPU-heavy work in handlers** — offload to a worker.

## Useful default scripts

```toml
# pyproject.toml — minimal
[tool.ruff]
line-length = 100

[tool.mypy]
strict = true

[tool.pytest.ini_options]
addopts = "-ra --cov --cov-fail-under=80 --strict-markers"
```
