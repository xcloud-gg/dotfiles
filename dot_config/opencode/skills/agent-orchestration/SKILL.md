---
name: Agent Orchestration
description: Decompose large tasks and delegate to subagents with clear scope, parallel work, and verified integration
---

# Agent orchestration

Use for work too large or too broad for one linear pass: cross-cutting changes,
multi-package refactors, investigations, and reviews.

## Decompose

Split by independent deliverable, not by activity. Good slices:

- Map an unfamiliar subsystem and return entry points and data flow.
- Implement one vertical behavior end to end.
- Reproduce and isolate one failure.
- Review a finished diff against a fixed checklist.
- Research one external question with primary sources.

Bad slices: "look at the code", "fix the tests", "make it better".

## Brief each subagent

Include:

- The goal and the definition of done.
- The exact paths, symbols, and constraints.
- What not to touch.
- The deliverable format and where to report.
- Whether it may edit files or only read.

A subagent starts with fresh context; do not make it rediscover the project.

## Run in parallel

Independent reads, research, and reviews can run at once. Keep dependent work
sequential. Do not delegate final integration or the decision that requires the
whole picture.

## Reconcile

- Verify each result against the code or a command; do not accept a claim
  because it sounds confident.
- When reports conflict, ask for evidence and reproduce the disputed point.
- Merge overlapping findings and discard duplicates.
- Keep the user informed at checkpoints, not on every subagent message.

## Finish

Integrate the work yourself. Run the real verification suite. Report the outcome,
what each subagent contributed, and any gap that remains.
