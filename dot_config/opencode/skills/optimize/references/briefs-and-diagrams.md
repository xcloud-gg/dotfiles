# Briefs and diagrams

## Subagent brief template

```text
Goal: <one sentence>
Scope: <exact paths>
Definition of done: <observable result>
Constraints: <what not to touch, secrets, ownership>
Read-only: <yes/no>
Deliverable: <format, max lines>
Evidence: cite path:line, command output, or URL for every claim.
```

Give every subagent the scope manifest and the prior findings. A subagent starts
with fresh context; do not make it rediscover the project.

## Advisor PLAN template

The pipeline consumes the `PROCEED|ADJUST|STOP` subset of the advisor's
canonical verdict set (`agents/advisor.md`: `PROCEED | ADJUST | STOP | APPROACH |
INSUFFICIENT_EVIDENCE`). If the advisor returns `APPROACH`, treat it as
`ADJUST`; `INSUFFICIENT_EVIDENCE` is `STOP`.

```text
PLAN checkpoint (no durable edits yet).
Task: <one sentence>
Scope: <paths>
Verified evidence: <commands + short outputs>
Proposed change: <bullets with exact files>
Risks / rollback: <bullets>
Decisions needed: <bullets>
Return: VERDICT: PROCEED|ADJUST|STOP, then ≤8 findings with concrete fixes.
```

Launch with the auto-routed funded cross-vendor seat selected by
`skills/advisor/SKILL.md` §0 (orthogonal to the live session vendor), save the
`sessionID` as `planThread`, and end the turn. Adopt only verified findings.

## Advisor DONE template

```text
DONE checkpoint (fresh witness, no prior context).
Acceptance criteria: <verbatim>
Artifact manifest: <paths + sha256>
Gate 1: <command> -> exit <code>, <summary>
Gate 2: <reviewer verdict + findings>
Gate Jev: <pass | JEV_UNAVAILABLE: reason>
Docs: <path>
Return: VERDICT: PROCEED|ADJUST|STOP, then remaining findings.
```

Omit `sessionID` so the witness is un-anchored. Any material edit after DONE
voids it.

## BEFORE / AFTER ASCII template

Use a single diagram pair, aligned and readable at 100 columns:

```text
BEFORE                                      AFTER
┌──────────────────────────────┐            ┌──────────────────────────────┐
│ OpenCode TUI                 │            │ OpenCode TUI                 │
│  ├─ attention: notif + sound │            │  ├─ attention: off           │
│  └─ session.permissions:     │            │  ├─ session.permissions:     │
│       autoaccept             │            │  │    prompt                  │
│                              │            │  └─ /auto (session-scoped)   │
│ Herdr                        │            │                              │
│  ├─ system toast             │            │ Herdr: sole alert owner      │
│  └─ sound                    │            │  ├─ system toast             │
│                              │            │  └─ sound                    │
└──────────────────────────────┘            └──────────────────────────────┘
```

Follow the diagrams with a change table:

| File | Before | After | Why | Rollback |
| --- | --- | --- | --- | --- |
| `<path:line>` | `<old>` | `<new>` | `<reason>` | `<restore>` |

## Report format

1. Result in one sentence.
2. What changed, with `path:line`.
3. Verification: exact commands and exit codes.
4. Advisor verdicts and which findings were adopted or refuted with evidence.
5. Docs path.
6. Remaining risk, omissions, and N/A checks with reasons.
