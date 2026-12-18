---
name: Agent Orchestration
description: "Use when a task is too large or broad for one linear pass: decompose into subagents with clear scope, parallel work, and verified integration"
---

# Agent orchestration

Use for work too large or too broad for one linear pass: cross-cutting changes,
multi-package refactors, investigations, and reviews.

## 1. Decompose

Split by independent deliverable, not by activity. Good slices:

- Map an unfamiliar subsystem and return entry points and data flow.
- Implement one vertical behavior end to end.
- Reproduce and isolate one failure.
- Review a finished diff against a fixed checklist.
- Research one external question with primary sources.

Bad slices: "look at the code", "fix the tests", "make it better".

For read-only audits, `swarm` owns the parallel-slice deltas (read-only
constraint, severity format, spot-check rule) on top of this checklist.

## 2. Brief each subagent

Include:

- The goal and the definition of done.
- The exact paths, symbols, and constraints.
- What not to touch.
- The deliverable format and where to report.
- Whether it may edit files or only read.

A subagent starts with fresh context; do not make it rediscover the project.

## 3. Run in parallel

Independent reads, research, and reviews can run at once. Keep dependent work
sequential. Do not delegate final integration or the decision that requires the
whole picture.

## 4. Reconcile

- Verify each result against the code or a command; do not accept a claim
  because it sounds confident.
- When reports conflict, ask for evidence and reproduce the disputed point.
- Merge overlapping findings and discard duplicates.
- Keep the user informed at checkpoints, not on every subagent message.

## 5. Finish

Integrate the work yourself. Run the real verification suite. Report the outcome,
what each subagent contributed, and any gap that remains.
