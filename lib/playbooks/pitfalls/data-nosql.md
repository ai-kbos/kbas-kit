# Pitfalls — NoSQL (Document / KV / Wide-column)

> Author: Gautam V · Version: 1.0.0

## Modeling

- **Relational thinking forced into a doc store** — model by access pattern.
- **Unbounded array fields** — split into a separate collection / row.
- **Hot partitions / hot keys** — design key distribution.
- **Single index assumption** — DynamoDB / Cassandra: model GSIs/secondary indexes for every access path.

## Consistency

- **Reads after writes assumed strong** — most are eventually consistent by default.
- **`ConsistentRead = true` everywhere** — cost / latency hit.
- **Compare-and-swap missing** for concurrent updates — version field or conditional updates.

## Mongo

- **`find()` on unindexed fields** in production.
- **`$where`** — lock + slow.
- **No schema validation** — drift.
- **`updateOne` matching multiple — silent partial update.**
- **Sharded collections with low-cardinality shard keys.**

## DynamoDB

- **Scan in production paths.**
- **PutItem of giant items** — 400KB limit.
- **TTL as a "delete strategy" for regulated data** — confirm retention.
- **No backups** — PITR off by default historically.
- **No DDB Streams enabled** when integrations expect change events.

## Cassandra / Scylla

- **`ALLOW FILTERING`** in production.
- **No partition cap awareness** — wide rows kill performance.
- **Tombstone storms** from heavy delete patterns.

## Redis

- **Treating Redis as a primary store** without persistence considered.
- **`KEYS *`** in production.
- **No eviction policy** when used as cache → OOM.
- **Pipeline-less round-trips in hot paths.**
- **Sharing a Redis with sensitive data without ACLs.**

## Elasticsearch / OpenSearch

- **No mapping defined** — dynamic mapping explosion.
- **`scroll` API for paginated UI.**
- **`fielddata: true` on text fields** — heap killer.
- **Reindex without alias swap** — downtime.

## General

- **Indexes added freely** without write-amplification awareness.
- **Backup strategy "the cloud handles it".**
- **No DR exercise** for the primary store.
