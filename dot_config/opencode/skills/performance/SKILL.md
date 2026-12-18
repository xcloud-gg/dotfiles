---
name: Performance
description: Use when something is slow or memory-heavy, or a performance claim needs proof — baseline, profile, find the dominant cost, change one thing, re-measure
---

# Performance work

Use when something is slow, uses too much memory, or must meet a latency or
throughput target.

## 1. Measure first

Never optimize from intuition. Establish:

- The metric that matters: p50/p95/p99 latency, throughput, memory, CPU, bundle
  size, query time, or cost.
- The workload: input size, concurrency, cache state, and hardware.
- A reproducible command or benchmark, and a baseline number.

```sh
# examples; use what the project provides
hyperfine --warmup 3 './bench.sh'
node --cpu-prof app.js
py-spy record -o profile.svg -- python app.py
EXPLAIN ANALYZE <query>;
```

## 2. Find the dominant cost

- Profile, do not guess. Look for the widest bar or the hottest stack.
- For I/O-bound work, check round trips, N+1 queries, serialization, and payload
  size before micro-optimizing CPU.
- For memory, check retention and allocation rate, not only peak usage.
- For frontend, check bundle size, render blocking, layout shift, and long tasks.

## 3. Change one thing

Pick the smallest change that addresses the dominant cost. Common wins:

- Remove an N+1 query or add a missing index.
- Cache a pure, expensive result with a clear invalidation rule.
- Batch or parallelize independent I/O with a bounded concurrency.
- Stream instead of buffering a large payload.
- Avoid repeated work in a hot loop; hoist invariants.
- Reduce serialized payload or response size.

Do not add a cache, worker, or dependency before measuring that it helps.

## 4. Verify

Re-run the same benchmark under the same conditions. Report baseline, change,
result, and variance. Watch for regressions in the other direction (memory,
complexity, cold start). If the result is within noise, say so.
