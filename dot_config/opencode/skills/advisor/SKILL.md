---
name: Advisor (Cross-Vendor Second Opinion)
description: Use when the operator invokes @advisor or /advisor, when stuck after two failed attempts, or before committing to / signing off on high-stakes architecture, migrations, auth, or cross-cutting changes
---

# Advisor — V3+ ("Thread for Planning, Blind Witness at DONE")

Consult a **top-tier cross-vendor frontier subagent** at the decision points
where independent judgment changes the outcome — never on trivial turns.

## 1. Pick the best-fit model for the task (see `references/routing-table.md`)

There is exactly **one** `advisor` agent. Route by **task type**, choose the
model override, and confirm it is not the executor's own vendor (the default
executor is DeepSeek, so every option below is orthogonal).

| Task / checkpoint | subagent `model` override |
| --- | --- |
| Architecture, design, irreversible forks | `ollama-cloud/kimi-k3.1-pro#high` |
| Code review, correctness, security, debugging | `ollama-cloud/kimi-k3.1-pro#high` |
| Data / SQL / migrations | `ollama-cloud/kimi-k3.1-pro#high` |
| Research, docs, long context | `ollama-cloud/kimi-k3.1-pro#high` |
| Cheap second opinion / panel filler | `ollama-cloud/kimi-k3.1-pro#high` |

Every seat above is `ollama-cloud/kimi-k3.1-pro#high`, which answered real advisor
requests on 2026-12-06. `google/gemini-4-neon` passed a one-line request that day
but failed two real advisor requests with "Requests ending with a model turn are
not supported", so it is not an advisor seat. The original routes, and how to
restore them once the workspace has credits, are in `references/routing-table.md`.

Launch with
`subagent({ agent: "advisor", model: "<tabled model>", description, prompt })`.
For a panel, run two `advisor` children with models from different vendors. When
every working seat is one vendor, report "two-vendor panel unavailable" instead of
launching two seats from the same vendor. Only the primary session agent
consults; subagents never call `advisor`.
`references/routing-table.md` lists the matching cheap executor tier and the
escalation ladder.

## 2. Three checkpoints & session isolation

Target **2 calls** on an advised task (cap at **3** without operator approval).
The final check is exempt from the cap: see section 5.

1. **`PLAN` (post-orientation, pre-write)** — read the relevant files first so
   the brief has real pointers, then consult *before* editing. Default to **1
   neutral-options round**; use 2-round blind `PLAN` -> `REVEAL` (same
   `sessionID`) only when you already hold a strong preferred design or face
   deep architectural ambiguity. Save the returned `sessionID` as `planThread`.
2. **`STUCK` (after 2 distinct failed attempts)** — pass `sessionID: planThread`
   (if same eligible seat) with a delta brief of verbatim symptoms and ruled-out
   attempts. Ask for the cheapest observation that falsifies remaining causes.
3. **`DONE` (after durable writes + verification runs)** — **OMIT `sessionID`**
   to spawn a **fresh, un-anchored blind witness**. Withhold your implementation
   story and any prior `PLAN` approval; pass only verbatim task/acceptance
   criteria, the exact diff/artifact manifest, and command exit codes + outputs.
   (Skip `DONE` if an independent cross-vendor `reviewer` run already audited
   the exact same final artifact.)

Read `references/briefs.md` for the exact `PLAN`, `REVEAL`, `STUCK`, `DONE`, and
`PANEL` templates. Never paste `.env`, keys, or secrets into a brief.

## 3. OpenCode V2 async turn rule (critical)

`subagent` always runs in the background and returns `sessionID` immediately.
At a blocking checkpoint (`PLAN` before edits, `REVEAL`, or `DONE` before
claiming completion):

- Launch the `advisor` subagent, briefly tell the user what checkpoint is in
  flight, and **end your turn immediately**.
- Do **not** edit files, poll, or declare the task complete while waiting for
  `<background-result kind="subagent">`.
- Reject stale, failed, or mismatched reports; material edits after `DONE`
  invalidate that sign-off.

## 4. Reconcile by evidence, never blind obedience

- Verify every cited `path:line` or API claim against the repo / `context7`
  before changing code. A passing happy-path test does not refute a missing
  invariant; primary source code or official docs refuting a claim does.
- If a `STOP` verdict conflicts with verified evidence, send at most **1**
  reconcile follow-up (`I verified X at path:line; you assumed Y`), then surface
  any remaining tie to the operator.
- Always report the advisor's `VERDICT` line and state concisely which findings
  you adopted and which you refuted with evidence.

## 5. Finish until the goal is met

A final `DONE` check is **always allowed** and never counts against the cap in
section 2. Edits made after a `DONE` verdict void that verdict, so every further
round of edits is followed by a fresh `DONE` witness.

When a `DONE` witness returns anything other than `PROCEED`:

1. Check each finding against the code or a command, as in section 4. Report a
   finding that the evidence refutes to the operator instead of "fixing" it.
2. For `INSUFFICIENT_EVIDENCE`, run the checks the witness says it could not
   make, or supply what it lacked, so the next witness can judge.
3. Fix each finding that holds with the matching specialists: the `tester`
   subagent writes or repairs tests and runs the narrowest meaningful check, and
   the `devops` subagent handles pipelines, containers, deployment and
   infrastructure changes.
4. Re-run the full verification suite, then launch a fresh `DONE` witness.

Repeat until the witness returns `PROCEED`, only refuted findings remain, or the
operator ends the loop. Never make a check pass by weakening it.
