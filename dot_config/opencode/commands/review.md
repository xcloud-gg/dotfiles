---
description: Review the current changes for correctness, regressions, and missing tests
agent: reviewer
subagent: true
---

Review the current work in this repository.

Scope: $ARGUMENTS

If no scope is given, review the working-tree diff and any staged changes. Read
the surrounding code and tests, not only the diff. Report findings by severity
with `path:line`, why each matters, and a concrete fix. End with a verdict.
