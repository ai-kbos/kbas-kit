# Pitfalls — JVM (Java / Kotlin / Scala)

> Author: Gautam V · Version: 1.0.0

## Build

- **Mixing Maven and Gradle** in one project.
- **Floating `latest.release` versions** in Gradle.
- **`mavenLocal()` in CI builds** — non-reproducible.
- **`compileOnly` for runtime deps.**
- **No reproducible-builds settings** (`preserveFileTimestamps=false`, `reproducibleFileOrder=true`).

## Concurrency

- **`ExecutorService` without bounded queue** — OOM under load.
- **`ForkJoinPool.commonPool` for blocking I/O.**
- **`CompletableFuture` chains without explicit executor** — runs on common pool.
- **`synchronized` on `this`** — leaks lock to callers.
- **`volatile` used as a substitute for atomics.**

## Spring / Spring Boot

- **`@Autowired` field injection** — prefer constructor injection.
- **`@Transactional` on private methods or self-calls** — silently no-op.
- **Open-session-in-view** — N+1 queries hidden by lazy loading.
- **`@RestController` returning entities directly** — leak ORM internals.
- **`spring.profiles.active=prod,dev`** — conflicting profiles.

## JPA / Hibernate

- **`FetchType.EAGER`** as default on collections — N+1 footgun.
- **`@OneToMany` without mappedBy** — duplicate joins.
- **`@Modifying` queries without `@Transactional`.**
- **`session.flush()` deep in business logic** — hides ordering issues.

## Kotlin

- **`!!` non-null assertions** — eliminate or comment.
- **`runBlocking` in production code** outside the entry point.
- **`GlobalScope.launch`** — leaks beyond cancel boundaries.
- **`object` singletons holding state** — testing pain.

## Logging

- **`System.out.println`** — use SLF4J.
- **String concat in log statements** — use parameterized logs.
- **Logging at INFO every request body** — PII / token leaks.

## Testing

- **Mocking statics/finals via PowerMock** — refactor instead.
- **Spring context per test** — slow CI; prefer slice tests (`@WebMvcTest`, `@DataJpaTest`).
- **Testcontainers without explicit version pin.**
