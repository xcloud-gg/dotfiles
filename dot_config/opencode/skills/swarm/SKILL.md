---
name: Swarm
description: Use when a broad read-only audit or investigation needs parallel subagent slices, one self-contained brief per slice — fan out, then reconcile and verify every finding with evidence; useful for whole-setup sweeps or investigations too broad for one linear pass.
---

# Swarm

Run a broad audit as parallel, read-only subagent slices and merge the results
into one verified report. Slice decomposition, brief content, and reconcile
discipline are owned by `agent-orchestration`; this skill adds the
read-only-audit deltas:

1. **Slice by area, not by activity.** Every slice must be **independent** (no
   slice needs another's output), **read-only** (subagents report; they never
   edit or restart services), and **bounded** (small enough to fully verify in
   one pass).
2. **Brief each slice** with the `agent-orchestration` brief checklist plus
   the read-only constraint and the deliverable format
   `severity | path:line | evidence | suggested fix`
   (severity ∈ blocker/major/minor/nit).
3. **Reconcile the deltas:** spot-check every blocker/major finding against
   the file yourself before it enters the report; discard anything
   unverifiable; deduplicate across slices keeping the best-evidenced version;
   merge into one severity-ordered report noting which slice found what.
4. **Finish:** the orchestrator owns the final report and any fixes. Never let
   a subagent apply changes from a swarm run.

Example slice groups for an OpenCode sweep: (1) config + CLI/TUI files,
(2) skills + commands, (3) agents + plugins + MCP + runtime logs.
