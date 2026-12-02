---
name: performance-optimization
description: Spring Boot 4 / JVM performance work — measure first, then fix. Profiling (async-profiler, JFR, JMH), Micrometer, common Spring antipatterns (N+1, unbounded lists, HikariCP sizing, virtual threads), caching, GC, and SLO-driven work. Used by `/plan` for risk callouts and by `/review` to flag perf regressions.
when_to_use:
  - Phase 3 (Plan) — when the design touches a hot path, a new query, a new external call, or anything with a stated SLO.
  - Phase 4 (Build) — when a task explicitly targets a performance fix or optimization.
  - Phase 7 (Review) — to flag N+1 queries, unbounded results, missing pagination, missing timeouts, or other antipatterns in the diff.
  - On-demand — user asks "is this fast enough?", "why is this slow?", or "tune the connection pool".
authoritative_references:
  - https://docs.spring.io/spring-boot/reference/index.html
  - https://docs.oracle.com/en/java/javase/25/
  - .windsurf/skills/spring-boot-4-conventions/SKILL.md
  - .windsurf/skills/spring-code-review-rubric/SKILL.md (section 10)
---

# Performance optimization (Spring Boot 4 / JVM)

## Rule zero: measure first

> No optimization without a profile or a benchmark. "It feels slow" is a hypothesis, not a finding.

If a PR labeled `perf` lands without a profile artifact, a JMH result, a flame graph, or a before/after metric screenshot, **request changes**. The artifact path goes in the PR description and in `05-implementation-log.md`.

Acceptable evidence:

- async-profiler flame graph (CPU or alloc) saved as SVG/HTML.
- JDK Flight Recorder recording (`.jfr`) with the relevant view captured.
- JMH benchmark output (`*.json` from `-rf json`) with before/after.
- Micrometer histogram screenshots (p50/p95/p99) from before and after.
- Database `EXPLAIN ANALYZE` output for the query in question.

## SLO-first, not optimization-first

Every perf claim is tied to a Service Level Objective. If there is no stated SLO, the work has no exit criterion — write the SLO first.

Template (the user fills the blanks; **never invent the numbers**):

```text
Endpoint:        <method> <path>
p50 latency:     ___ ms   (current: ___ ms)
p95 latency:     ___ ms   (current: ___ ms)
p99 latency:     ___ ms   (current: ___ ms)
Throughput:      ___ rps  (current: ___ rps)
Error budget:    ___ %    (window: ___ )
Measurement:     <Micrometer metric name + dashboard link>
```

If the user has not committed to numbers, file a `Q-NNN` in `01-spec.md` or `03-design.md` and halt.

## Project rules

You already know the standard JVM tooling (async-profiler, JFR, JMH, Micrometer, `EXPLAIN ANALYZE`) and the usual antipatterns (N+1, eager fetch, unbounded caches, missing timeouts). This section only lists what this toolkit **enforces** and what changed recently.

### Review blockers (rubric Section 10)

1. A controller returns `List<T>` without pagination (explicit `page`/`size` params) → **blocker**.
2. A service iterates an entity collection and triggers a query per element (N+1) → major.
3. Hikari `maximumPoolSize` changed without a measurement → request the profile.
4. `@Cacheable` added without a TTL **and** a size cap → **blocker**.
5. An outbound HTTP call (`RestClient` / `@HttpExchange`) added without explicit connect and read timeouts → **blocker**.
6. A duration recorded with a `Counter` instead of a `Timer` (with `publishPercentileHistogram(true)`) → request change.
7. A custom `Executor` replacing virtual threads without an ADR and a measurement → request change.

### Java 25 / Spring Boot 4 specifics

- **Virtual threads** (`spring.threads.virtual.enabled=true`): since JDK 24 (JEP 491), `synchronized` no longer pins the carrier thread, and `-Djdk.tracePinnedThreads` was removed — do **not** request `synchronized` → `ReentrantLock` rewrites on Java 25. Remaining pinning sources are native frames and some class-initialization paths; diagnose with the JFR `jdk.VirtualThreadPinned` event.
- **Connection pools stay bounded.** Virtual threads make DB pool starvation easier to hit, not harder. Size Hikari from measurement (`hikaricp.connections.active` / `pending`), starting near `(cores * 2) + 1`.
- **Large `ThreadLocal` state** multiplies per virtual thread; prefer `ScopedValue` (final in Java 25) for request-scoped context.
- **GC:** on Java 25, Generational ZGC is the latency-oriented choice for heaps above ~4 GB; G1 remains the default. Size with `-XX:MaxRAMPercentage`, not `-Xmx`, in containers.

## Before/after evidence

Every perf change appends to `05-implementation-log.md`:

```text
### T-NNN — perf

Hypothesis: <what we expected to improve>
Before:     <metric snapshot or JMH result, with units>
Change:     <what was changed, in one paragraph>
After:      <same metric, same workload, with units>
Evidence:   <path/url to flame graph, JFR file, or JMH JSON>
SLO impact: <p95 latency moved from ___ ms to ___ ms, error budget unchanged>
```

A perf change without this block fails review.

## Verification (before claiming the work is done)

- [ ] An SLO is written down with concrete numbers.
- [ ] A measurement artifact (profile, JFR, JMH, dashboard screenshot, EXPLAIN) is linked.
- [ ] A before/after delta is recorded in `05-implementation-log.md`.
- [ ] The change is gated by a feature flag if it is risky or behavior-altering.
- [ ] No new antipattern from the lists above was introduced.
- [ ] The review rubric Section 10 (Performance) checks all pass.
