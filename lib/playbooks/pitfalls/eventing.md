# Pitfalls — Eventing (Kafka / Kinesis / SQS / SNS / EventBridge / NATS / RabbitMQ)

> Author: Gautam V · Version: 1.0.0

## Schema / contract

- **No schema registry** — consumers parse defensively, then break silently.
- **Breaking schema change without versioning** — producers ahead of consumers.
- **Optional fields removed** without a deprecation cycle.
- **Enum values added** without a "fall-through" handler.
- **Nested envelopes** that consumers depend on by accident — define the contract.

## Idempotency

- **At-least-once delivery treated as exactly-once** — every consumer must dedup.
- **Idempotency key derived from a mutable field** — pick a stable surrogate.
- **Storing dedup state in memory only** — replays after restart double-process.

## Ordering

- **Assumptions of global ordering** in Kafka / Kinesis without a partition key strategy.
- **Partition key high cardinality but low utility** — hot partitions vs total ordering trade-off.
- **Consumer groups rebalanced under load** without rebalance-aware code.

## Backpressure

- **Unbounded consumer concurrency.**
- **`SubscribeAttributes / VisibilityTimeout`** mismatched with handler max runtime.
- **Dead-letter without alarm** — DLQs that fill silently.
- **DLQ replay without a triage step.**

## Producers

- **Fire-and-forget without ack handling.**
- **No retries / wrong retry policy** — infinite retries on poison messages.
- **Synchronous publish on the request path** — latency bomb if the bus is slow.
- **Outbox pattern missing** when the event must atomically reflect a DB state change.

## Consumers

- **Side-effects executed before recording the offset** — re-processing on retry.
- **Long-running handlers** holding partition leases.
- **Mixing fast and slow handlers** in one topic / queue.

## Observability

- **No correlation id** / `traceparent` propagated.
- **Metrics on producer side only**, not consumer side.
- **No "age of oldest message"** alarm.
- **No DLQ depth alarm.**

## Security

- **Unencrypted topics / queues** for sensitive data.
- **Topic access policies too broad** (`Action: "*"`).
- **PII in event payload** without retention / encryption strategy.

## Replay / DR

- **No replay tooling** when needed for re-processing.
- **Retention policy not aligned with replay needs.**
- **Schema migrations require replay**, but no playbook exists.
