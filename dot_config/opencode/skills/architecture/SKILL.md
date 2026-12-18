---
name: Architecture
description: Use when evaluating system design, boundaries, data flow, or tradeoffs before committing to an implementation
---

# Architecture

Use for new subsystems, cross-cutting changes, scaling problems, and decisions
that are expensive to reverse. For topology diagrams and design handoffs, use
`designer`.

## 1. Describe the system as it is

- Entry points and actors.
- Data flow: where data is created, transformed, stored, and read.
- Boundaries: modules, services, processes, and trust zones.
- State: source of truth, caches, derived data, and consistency guarantees.
- Failure modes: what happens when each dependency is slow, down, or wrong.
- Operational constraints: deploy model, latency budget, cost, team size.

Ground every claim in code or configuration. A diagram that is not true is worse
than none.

## 2. Evaluate options

For each viable option, state:

- Complexity added and where it concentrates.
- Blast radius of a change or failure.
- Reversibility: can we back out in a day?
- Operational cost: on-call, observability, migrations.
- Fit with the team's existing skills and patterns.

Prefer the simplest design that meets the actual requirement. Do not add a
queue, cache, service, or abstraction for a problem you do not have.

## 3. Decide and record

Write a short ADR: context, decision, alternatives, consequences. Include the
migration path and how you will know the decision was wrong.

## 4. Review questions

What is the source of truth? What happens on partial failure? How does this
scale by 10x? What is the rollback? Who operates it at 3 a.m.?
