# Pitfalls — Agentic AI / LLM-orchestrated systems

> Author: Gautam V
> Read by `agentdev`, `reviewer`, `security`, `qa`/`sdet` when `skills.roles` includes `agentdev`.
> Framework/model/vector-store agnostic on purpose — these hold regardless of LangGraph vs LangChain vs CrewAI vs a hand-rolled state machine, OpenAI vs Azure vs Bedrock vs Anthropic vs a local model, Pinecone vs pgvector vs Azure AI Search.

## Prompts as artifacts

- **Inline prompt strings in application code** — no version, no diff history, no rollback. Load from `stack.agentic_ai.prompt_storage`.
- **Unpinned/"latest" prompt in production** — a prompt edit ships with zero review trail. Version-pin every prompt-set; bump on breaking change.
- **Breaking output-schema change edited in place** — field added/removed/renamed in a live prompt version instead of a new version. Downstream parsers silently break.
- **No forbidden-pattern counterexample on a new rule.** A prompt rule stated only as "do X" invites the model to almost-do-X. Pair every non-trivial instruction with a concrete wrong-example when the project's authoring convention calls for it.
- **Cross-agent drift** — a wiring/schema/contract change lands in one agent's prompt but not the others that share the same contract (planner vs codegen vs reviewer prompts going out of sync).
- **No rule tier / ownership** — a house style that mixes "must never" rules with "prefer this" rules with no way to tell which blocks a release and which doesn't.

## Model gateway

- **Direct provider SDK import** (`openai`, `anthropic`, `boto3` bedrock client, etc.) anywhere outside the declared model gateway module. Blocks swap-ability, breaks central retry/cost/logging.
- **No timeout on a model call.** A hung provider call hangs the whole request/session.
- **No circuit breaker + deterministic fallback** on an external model call — one provider outage takes down every flow that depends on it.
- **Retrying a non-idempotent side-effecting tool call** on transient model failure — double-charges, double-sends.
- **Temperature/seed/tool_choice set ad hoc per call site** instead of declared once per prompt-set version — makes "same input, different output" undebuggable.

## Orchestration / flow

- **Orphan flow/agent** — not registered wherever the framework expects registration; invisible to anything that walks the graph.
- **Module-level mutable state** shared across sessions/requests — one user's context leaks into another's.
- **No audit trail** — nothing logs which node ran, in what order, with what input/output, for a given session.
- **Free-form JSON parsing of model output** without schema validation — a malformed response silently corrupts downstream state instead of failing loud.
- **Unbounded retry-with-repair loop** on a malformed agent response — no bound means a bad response can spin forever/burn budget.
- **No fallback path** when retries exhaust — the flow just errors out with no deterministic default.

## RAG / retrieval

- **Cross-tenant RAG query** — a retrieval call with no tenant/customer filter when the project has multi-tenant data. Silent data leak across customers.
- **No recall/precision baseline** — an index or chunking change ships with no eval showing it didn't regress retrieval quality.
- **Retrieval results fed to the model with no size/token bound** — one bloated document blows the context window or the cost budget.
- **Stale index with no refresh cadence documented** — retrieval quietly drifts from the source of truth.

## Eval / determinism

- **Prompt or agent change shipped with no eval/golden-set run.** No regression signal before merge.
- **"It worked when I tried it" as the only test.** One manual run is not a regression suite.
- **No determinism contract stated** — "same input → same output" not verified, and no documented tolerance for legitimate variance (e.g., due to retrieval or sampling).
- **Golden-set that only covers the happy path** — no adversarial/edge/failure cases (malformed tool response, provider timeout, empty retrieval).

## Cost / latency / observability

- **No per-node token/latency/cost budget stated in the LLD.** "Should be fast/cheap" is not a target.
- **No metrics emitted per node** (tokens, latency, errors, cost) — a cost or latency regression is invisible until the bill/complaint arrives.
- **No correlation/session id propagated** across model calls — impossible to reconstruct what happened in one session from logs.

## Security / privacy

- **PII or secrets logged as part of prompt/response logging.** Redact at the boundary before it ever reaches a log line.
- **User input concatenated directly into a system prompt with no delimiter/escaping discipline** — classic prompt-injection surface. Treat retrieved/user content as data, not instructions.
- **Tool/function schema not validated before execution** — a model can be induced to call a tool with attacker-controlled arguments; validate against the declared schema and reject unknown tools.
- **`eval`/`exec` on model output.** Never execute a model's output as code.

## Anti-pattern → severity guide (used by `aisdlc-discover` / `aisdlc-synthesize`)

| Anti-pattern | Default severity |
|---|---|
| Direct provider SDK call outside the gateway | S1 |
| Prompt shipped with no eval/golden-set run | S1 |
| Cross-tenant RAG query with no filter | S1 |
| Inline/unversioned prompt string | S2 |
| No circuit breaker / fallback on model call | S2 |
| No per-node cost/latency/token metrics | S2 |
| Cross-agent prompt drift (shared contract, one prompt updated) | S2 |
| Golden-set covers happy path only | S3 |
| Ad hoc temperature/seed per call site | S3 |
