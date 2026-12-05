---
description: Refactor the target while preserving behavior
agent: refactorer
subagent: true
---

Refactor: $ARGUMENTS

Establish a test safety net first. Define the target structure and why it is
better, then make small behavior-preserving steps, running the narrowest check
after each. Do not mix in feature work or bug fixes. Report the steps and the
final verification.
