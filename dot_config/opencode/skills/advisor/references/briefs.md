# Advisor Brief Templates

Rules for every brief:
1. **Quote, never paraphrase** the operator's request, constraints, and error output.
2. **Point, never narrate** (`path:line-range — role`, max 12 pointers).
3. **Redact secrets** — never include `.env` values, tokens, passwords, or `service.json`.
4. **Stay under ~60 lines** — trim repetitive log middle lines with `[...]`.

---

## 1. `PLAN` — Neutral Options (Default 1-Round)

```text
CHECKPOINT: PLAN
ROUTING: executor=<live-session-model> | advisor=<resolved-model> (<auto|explicit>)
TASK (verbatim): "<exact operator request>"
CONSTRAINTS: <hard requirements, invariants, non-goals>
POINTERS:
- <path:line-range> — <why relevant>
CLAIMS (unverified — check in repo):
- C1: <assumption> — verify at <path:line>
OPTIONS (unranked — do not assume a favorite):
- Option A: <concrete touch points, blast radius, rollback>
- Option B: <concrete touch points, blast radius, rollback>
QUESTION: Inspect the files, evaluate Options A/B (or a better Option C), and return your structured verdict.
```

## 2. `PLAN` (Blind Round 1) + `REVEAL` (Round 2, same `sessionID`)

Use when de-anchoring matters most (high ambiguity or strong prior preference).
Write your own candidate plan in your turn *before* launching Round 1, then omit it:

**Round 1 (new child):**
```text
CHECKPOINT: PLAN
ROUTING: executor=<live-session-model> | advisor=<resolved-model> (<auto|explicit>)
TASK (verbatim): "<exact operator request>"
CONSTRAINTS: <hard requirements, invariants, non-goals>
POINTERS:
- <path:line-range> — <why relevant>
CLAIMS (unverified — check in repo):
- C1: <assumption> — verify at <path:line>
QUESTION: No candidate plan is shown yet. After inspecting the files, what approach would you take and what would you refuse to do?
```

**Round 2 (`sessionID` from Round 1, sent ONLY after Round 1 completes):**
```text
CHECKPOINT: REVEAL
CANDIDATE PLAN (written before seeing your Round 1):
<exact plan steps and file touch points>
QUESTION: Compare this plan against your Round 1 approach using repository evidence. Concede where this is simpler/safer; flag where it breaks an invariant.
```

## 3. `STUCK` — After 2 Failed Attempts (reuse `planThread` if same seat)

```text
CHECKPOINT: STUCK
TASK (verbatim): "<exact operator request>"
SYMPTOM (verbatim):
<exact error / failing assertion / unexpected output>
REPRO COMMAND: `<exact command>`
ATTEMPTS SO FAR (chronological facts only, no pet theory):
1. Changed <path:line> (<what>) -> observed <exact result>
2. Changed <path:line> (<what>) -> observed <exact result>
FILES CHANGED SINCE LAST CHECK: <list of paths>
QUESTION: Where do our assumptions diverge from the code, and what is the single cheapest observation that falsifies the remaining causes?
```

## 4. `DONE` — Fresh Blind Witness (OMIT `sessionID`!)

Never pass `sessionID`, prior verdicts, or a story of how hard you worked.

```text
CHECKPOINT: DONE
TASK (verbatim): "<exact operator request>"
ACCEPTANCE CRITERIA:
1. <criterion>
2. <criterion>
ARTIFACT MANIFEST (base -> target, plus untracked files):
- Modified: <path:line-range>
- Added: <path>
DIFF SUMMARY / KEY HUNKS (sanitized):
<concise diff or exact changed file paths to read directly>
VERIFICATION RUNS:
- `<command>` -> exit <code>: <tail of output>
OMISSIONS / UNVERIFIED: <anything not run and why>
QUESTION: Audit the workspace files directly against TASK and ACCEPTANCE CRITERIA. What is broken, missing, unverified, or unsafe?
```

## 5. `PANEL` — Parallel Multi-Vendor Brief (Explicit Operator Opt-In)

Send the **byte-identical** `PLAN` (Blind Round 1) brief concurrently to two
`advisor` children with model overrides from different vendors (per the routing
table in `SKILL.md`). Do not mention the other child. Reconcile their returned
verdicts by checking cited `path:line` evidence — never by majority vote.
