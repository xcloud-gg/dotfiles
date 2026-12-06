---
description: Run the bounded, reversible @optimize pipeline (scope required)
subagent: false
---

Optimize: $ARGUMENTS

Load the `optimize` skill and follow it exactly:

1. Require an explicit scope. If none was given, ask one focused question and stop.
2. Classify ownership, deny secrets, and back up before writing.
3. Run parallel explore/researcher/architect/devops discovery.
4. Send the advisor PLAN and end the turn. Do not write while it is in flight.
5. Implement only after `PROCEED`/reconciled `ADJUST`.
6. Run Gate 1 (health-check), Gate 2 (fresh reviewer), and optional Jev.
7. Refactor at most three rounds; both gates must pass on the same artifact.
8. Write `~/docs/optimize-<scope>-<date>.md` with BEFORE/AFTER ASCII diagrams.
9. Send a fresh advisor DONE witness with no `sessionID` and end the turn.
10. Report only what the evidence proves.
