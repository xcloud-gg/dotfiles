---
name: Designer
description: Use when a brief asks for a system, infrastructure-topology, or game-studio design before implementation — ASCII diagrams, design docs, ADRs, discrepancy records, or implementer handoffs in the confirmed target workspace (default `~/xCloud/docs` for xCloud/aiOS work)
---

# Designer

Use when the deliverable is design intent before build: a topology or system
diagram, a design spec, an ADR, a discrepancy record, or a handoff packet in
the confirmed target workspace (default `~/xCloud/docs` for xCloud/aiOS work; otherwise the path the operator names). Do not use it to implement code (delegate), to polish
approved prose (use `docs`), or to choose between code approaches with file-level
touch points (use `architect`).

## Workflow

1. **Intake.** Restate the outcome and non-goals. Classify the brief as `infra`,
   `studio`, or `mixed`. Name the artifacts to produce.
2. **Ground.** Read `BASELINE.md` and `AGENTS.md` at the target root when
   present, plus the cited registry sections (for xCloud work, canonical is
   `~/xCloud/xcloud-docs/registry/xcloud.yaml`; the workspace copy
   `~/xCloud/xcloud.yaml` may diverge — see the unified design D-02). Log
   contradictions in `discrepancies.md` beside the artifacts before drawing
   anything. Every claim gets a label: Verified, Planned, Absent,
   Disputed, or Unverified (with source and date).
3. **Diagram.** Update the canonical UTF-8 box-drawing `.txt` per
   `references/diagram-conventions.md` (`aiOS-master-design §17` style):
   ≤100 columns, registry IDs or `D-###` discrepancy IDs on every node and edge,
   loopback-only services drawn inside their host boundary.
4. **Decide.** Write or update `decisions/DD-####-<slug>.md` (context, sources,
   decision, status). DD records capture design-locus/discrepancy decisions;
   system-design decisions belong to `architect` as ADRs. A disputed locus stays
   `disputed-unresolved`; never pick a winner silently.
5. **Hand off.** Produce `handoff/<YYYY-MM-DD>-<slug>.md` from the template in
   `references/review-gates.md`: scope, non-goals, input IDs, acceptance
   checks, rollback note, open questions.
6. **Verify.** IDs resolve in the canonical registry; no literal IPs, ports,
   accounts, or versions are restated (quoted discrepancy evidence excepted);
   links resolve; width passes. List any command you cannot run (no shell) for
   the lead, and mark those claims Unverified.
7. **Route review.** Architecture choices → `architect`; security-sensitive
   designs → `security`; rendered or game UI/UX → `frontend`; prose polish after
   approval → `docs`. See `references/review-gates.md`.

## Non-negotiables

- Link registry values by ID; never restate or edit them here.
- Confirm the target workspace root before writing and never write outside it.
  `mimir-hq` is a DNS host, not a repository; disambiguate host IDs from paths
  in diagrams and prose.
- With no shell, never claim a command passed. State the exact command and
  leave verification to the lead.
- One skill, one job: intent before build. Implementation belongs to the
  specialists named in the handoff.

## Test the skill itself

Per `skill-authoring`: a design brief (“draw the core/thor/loki/freyr topology
and hand it off”) must trigger this skill; an unrelated implementation request
(“fix this failing test”) must not.
