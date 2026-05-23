# Pitfalls — Relational data (Postgres / MySQL / SQL Server / SQLite)

> Author: Gautam V · Version: 1.0.0
> Read by `data`, `bedev`, `reviewer`.

## Schema

- **No PK on a table.** Even append-only logs benefit from a PK.
- **Surrogate `id` *and* a natural key without a UNIQUE constraint** on the natural key.
- **`VARCHAR` without length** in MySQL.
- **`TEXT` for IDs.** Use proper types (UUID, BIGINT).
- **Booleans stored as VARCHAR("Y"/"N")** — use BOOLEAN (or INT 0/1 with CHECK).
- **Timestamps without timezone** in Postgres — use `timestamptz`.
- **Soft delete inconsistent** across tables (some `is_active`, some `deleted_at`, some no flag).
- **Required audit columns missing** — `created_user / updated_user / created_ts / updated_ts` policy from `agents.config.yaml.data.audit_columns`.

## Indexes

- **Index on every column** — write amplification + storage waste.
- **No index on FKs** — joins go full scan.
- **Composite index ordering wrong** for the access pattern.
- **Partial indexes missing** for soft-deleted-rows-mostly tables.
- **JSON column queried by path without an expression index.**

## Migrations

- **DDL + DML in one migration** that can't be rolled back atomically.
- **Adding a NOT NULL column without a default** on a populated table.
- **Renaming a column** without a multi-step rollout (add new, dual-write, switch reads, drop old).
- **Locking migrations on a hot table** during business hours.
- **Editing a shipped migration** instead of writing a new one.
- **Using `IF EXISTS` to silently swallow drift.**

## Queries

- **String interpolation** instead of parameterization.
- **`SELECT *`** in production code paths.
- **`OFFSET` for deep pagination** — use keyset pagination.
- **`LIKE '%foo%'`** without trigram or full-text index.
- **`ORDER BY RAND()`** for random rows.
- **`COUNT(*)` over the whole table** for a "rough" count — use estimates (`reltuples` in PG).

## Transactions

- **Implicit transactions** crossing service / external calls.
- **Long transactions** holding locks while calling third parties.
- **Read-modify-write race** without `SELECT … FOR UPDATE` or optimistic versioning.
- **Isolation level not chosen consciously** — default is RC in PG / RR in MySQL; surprises differ.

## Idempotency

- **Mutating endpoints with no idempotency strategy** — pick natural-key dedup, idempotency-key column, or `INSERT … ON CONFLICT DO NOTHING / DO UPDATE`.
- **Idempotency-key column with no expiry**.
- **Retry-on-failure that re-creates rows** because the partial success wasn't recorded.

## PII / regulated data

- **PII columns unencrypted** in tables that store regulated data.
- **PII in logs** because the query result is logged verbatim.
- **No retention / deletion policy** for tables with regulated data.

## Connection management

- **Pool too small** — saturation under load.
- **Pool too big** — DB CPU saturation.
- **Idle connections not reaped** — DB max-conn ceiling reached.
- **Long-running cursor / streaming query** holding a connection.

## Cross-DB / cross-context

- **Cross-database joins** across bounded contexts — break the boundary.
- **Reading another service's tables** instead of calling its API.
- **Foreign keys across DBs** — usually unenforced.

## Views / materialized views

- **Materialized views without a refresh schedule.**
- **Views that hide N+1 queries** behind a single `SELECT`.
- **Recursive CTEs without termination guards.**

## Vendor-specific surprises

- **Postgres: serial vs identity** — prefer identity in modern code.
- **Postgres: `text` vs `varchar`** — `text` is fine; CHECK constraints for length when needed.
- **MySQL: `utf8` is a 3-byte trap** — use `utf8mb4`.
- **MySQL: `ON UPDATE CURRENT_TIMESTAMP`** changes meaning across versions.
- **SQL Server: NOLOCK** lets you read mid-transaction garbage.
- **SQLite: types are advisory** — application-side validation matters.
