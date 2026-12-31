---
name: Advisor Router
description: Route the operator's current or new message to the best-suited model and return that model's answer. Invoke as @advisor-router <request>, or @advisor-router alone to route the current message.
metadata:
  opencode/autoinvoke: false
  version: "1.2.0"
---

# Advisor

`@advisor-router` turns the current or new operator message into a routed delegation:
classify the request, pick the model whose capability matches it, send a
self-contained brief to that model as a subagent, and return **that model's
answer**. The current session model only routes and relays; it does not answer
the request itself.

## Contract

1. **The answer must come from the advisor model.** Do not pre-solve the task,
   do not answer it yourself and then delegate, and do not present your own
   text as the advisor's. The only exception is when delegation is impossible or
   the operator explicitly asks you to answer directly: then label the reply
   `unrouted:` and say why.
2. **Never change the session model or global settings.** An OpenCode skill
   loads instructions; it cannot retarget the session. Delegation is the
   mechanism.
3. **Resolve models live.** Model IDs and variants change. Read
   `references/model-policy.json`, then confirm against the model-listing tool
   (`tools.opencode.models` in Code Mode, or the shell fallback
   `opencode models`). Never invent an ID the runtime does not list.
4. **Route up when unsure.** A wrong cheap answer costs more than the tokens
   saved. Pick the lowest tier that can *verifiably* handle the task; when
   genuinely uncertain, add 2 to the score (clamped at 12).
5. **Disclose substitutions.** If the routed model differs from the first
   choice, say which model answered and why.
6. **The mention is the authorization.** `@advisor-router` is the operator explicitly
   asking the router to choose the model. Outside this skill, never override a
   model unasked.

## 1. Resolve the request

Precedence: **reply > explicit text > preceding message**. The "current"
message is the one that invoked the skill when it carries text; otherwise it is
the preceding operator message.

| Invocation | Request |
| --- | --- |
| `@advisor-router` in a reply | The replied-to message |
| `@advisor-router <text>` | `<text>`, verbatim |
| `@advisor-router` or `@advisor-router <flags only>` in its own message | The immediately preceding operator message |
| `@advisor-router continue <text>` | `<text>`, resuming the last routed thread |

When the mention and the request are in the same message, that message is both
the "current" and the "new" message. Strip the mention and flags before
delegating. Keep the operator's wording; do not paraphrase requirements,
constraints, or examples.

Flags (any position after `@advisor-router`):

| Flag | Effect |
| --- | --- |
| `--tier fast\|balanced\|frontier` | Floor the tier; ignored with disclosure when `--model` is set |
| `--model <provider/model[#variant]>` | Pin the model exactly; overrides the policy |
| `--effort low\|medium\|high\|max` | Pin the reasoning variant; overrides a `#variant` suffix |
| `--agent explore\|general` | Pin the subagent type |
| `--dry-run` | Print the routing decision and stop |
| `--quiet` | Omit the "working" line and the success header |
| `--escalate` | One tier above the last route; automatic routing only, ignored with disclosure under a pin |
| `--vision` | Add the vision capability requirement |

## 2. Build a task card (do not solve the task)

Score six signals from the request's *shape*, not its length. 0 = cheap-safe,
1 = moderate, 2 = needs the strongest model. Full rubric:
`references/routing.md`.

| Signal | 0 | 1 | 2 |
| --- | --- | --- | --- |
| Verification difficulty | tests/schema/compiler catch errors | clear review criteria | correctness is a judgment call |
| Reasoning depth | 0–2 dependent steps | 3–5 steps, known procedure | many steps; errors compound |
| Ambiguity | fully specified | one or two minor choices | underspecified or conflicting constraints |
| Cost of error | loud and reversible | quiet but recoverable | silent and expensive, or irreversible |
| Context load | short, no tools | several files or a moderate document | >~60K tokens or an agent loop |
| Novelty | known pattern | familiar pattern, new place | new design or unfamiliar domain |

Sum → tier: **0–3 fast**, **4–7 balanced**, **8–12 frontier**. Clamp the sum at
12. When genuinely unsure, add 2 (still clamped), then bucket.

Hard requirements come from the input and the deliverable, and may only raise
the tier:

- Images, audio, video, PDF → a model whose input modalities include that type.
- Context above ~60K tokens → a model whose window fits: `context ≥ 1.5 ×
  estimated input`. Window size is a filter, never a ranking.
- More than ~64K output tokens → a model whose output limit fits the
  deliverable.
- Irreversible or outward-facing action (send, delete, deploy, pay) → at least
  balanced; frontier when hard to undo.
- Tools or multi-step work → not fast.

Floors from the score: ambiguity 2 → at least balanced; cost of error 2 → at
least balanced.

Precedence, highest first:

1. `--model` — exact pin, no substitution. `--effort` overrides a `#variant`
   suffix if both are given.
2. `--effort` — exact; it must exist on the chosen model.
3. `--tier` — a floor; ignored when `--model` is set.
4. `--vision` — adds the vision requirement.
5. Hard requirements above.
6. The six-signal score.
7. Uncertainty adjustment.
8. `--escalate` — automatic routing only; ignored with `--model` or `--tier`.

`--agent` affects only the subagent type, never model routing. A pin that cannot
be honored stops and asks; a flag overridden by a higher-precedence pin
(`--tier` under `--model`, `--escalate` under `--model` or `--tier`) is ignored
with a one-line disclosure. Never degrade silently.

## 3. Pick model + effort

Read `references/model-policy.json` and apply its `guardrails`:

- Enforce `max_delegations_per_request` (step 5).
- If a candidate reports a non-zero cost and `ask_before_paid_model` is true,
  ask the operator before delegating.
- Never spawn a recursive advisor.

Candidate search:

1. Determine required capabilities: input modalities, minimum context
   (`1.5 × estimated input`), minimum output.
2. Start at the scored or pinned tier and walk **up** to frontier. Never drop
   below it.
3. In each tier, keep only IDs that are available, not blocklisted, and meet
   every capability requirement. Pick the first survivor.
4. If every tier is empty, concatenate the matching `special` lists, filter them
   by the same exact requirements, and pick the first. Disclose the tier change.
5. If nothing fits, report that no suitable model is exposed.

Only automatic routing may fall back upward. An explicit `--model` or
`--effort` that cannot be honored stops and reports what is available.
`--tier` is a floor, so a hard requirement may raise it, with disclosure.

Effort target: fast → `low`, balanced → `medium`, frontier → `high`. Use
`xhigh`/`max` only for frontier work with many dependent steps. Resolve an
**automatic** target against the model's live `variants`:

- No variants listed → omit the variant entirely.
- fast → largest variant at or below the target; if none, the smallest.
- balanced / frontier → smallest variant at or above the target; if none, the
  largest.

For an **explicit** `--effort` or `#variant`, require an exact match; if it is
absent, stop and report. Never substitute an explicit effort.

## 4. Choose the subagent and write the brief

| Request shape | Agent |
| --- | --- |
| Read-only lookup, search, summarization, explanation | `explore` |
| Needs tools, files, web, or multi-step work | `general` |

The subagent starts with fresh context, so the brief must stand alone:

```text
ROLE: advisor
You are answering on behalf of the operator. Return the final answer, not a
plan, unless a plan is what was asked for. Do not spawn further subagents.

TASK
<the operator's request, verbatim>

CONTEXT
- Workspace: <path>
- Relevant files: <paths + short excerpts>
- Constraints: <style, deps, compatibility, deadline, things not to change>
- Prior attempts / evidence: <errors, test output, decisions already made>
- Open questions: <what is genuinely undecided>

ATTACHMENTS
- <absolute path to each image, PDF, or document> — read it before answering

DELIVERABLE
<format, length, audience, must-include items>

RETURN
Answer first. Then: assumptions, confidence, what would change the answer,
and the check that would verify it.
```

- Pass files by **absolute path**; the child reads them. Do not describe an
  attached image or document from memory.
- For long material that exists as a file, pass the path instead of a summary.
  If it exists only in the conversation and fits, pass the relevant text in
  full; otherwise summarize and say what was dropped.
- If a media input has no accessible path, tell the operator the advisor cannot
  see it, and ask for a file.
- Never include unrelated history or secrets.

## 5. Delegate, then stop

Spawn with an explicit model:

```json
{ "agent": "general", "model": "provider/model#variant", "description": "...", "prompt": "..." }
```

For a follow-up to the same consultation, resume it instead of re-sending the
brief:

```json
{ "sessionID": "ses_...", "prompt": "<the new question>" }
```

Subagents run in the background. The call returns a `sessionID` immediately; the
answer arrives later as a `<background-result>` when the child goes idle. So:

- **Spawn, then end the turn** with one line: `advisor → model · tier/effort — working`.
- **Do not poll, sleep, or spawn a duplicate.** Wait for the background result.
- When it arrives, relay it (step 6). A spawn acknowledgement is not an answer.
- A bad result gets one retry with a tighter brief, then one escalation. That is
  the cap: **three delegations per request**. Never re-run the same model on the
  same evidence.
- A result is bad when it is empty, off-topic, or fails a verification step. A
  plan is bad only when the request asked for an answer or implementation.
- If a pinned `--agent` is denied, stop and report. If the agent was chosen
  automatically, try the other agent once; if both are denied, answer with an
  `unrouted:` label and say why.
- If delegation is impossible, say so and answer with an `unrouted:` label.

## 6. Relay the answer

When the background result arrives, use this format:

```text
**advisor → <provider/model> · <tier>/<effort>**
<the advisor's answer, preserved>
```

Then, only when useful: one line on assumptions or the next check. `--quiet`
suppresses the "working" line and this success header, but never a fallback
note, an `unrouted:` label, or `--dry-run` output. Add `(fallback: <reason>)`
when the routed model was not the first choice.

Do not add your own analysis on top of the answer. If you disagree with it,
say so in one separate sentence after the answer.

## Failure modes

| Symptom | Action |
| --- | --- |
| Model not in the live list | Automatic: next candidate. Explicit pin: stop and report |
| Requested variant absent | Automatic: nearest by the rule above. Explicit: stop and report |
| Pinned model lacks the needed modality/context | Stop and ask: override the pin, or route to a capable model |
| Attachment has no accessible path | Say the advisor cannot see it; ask for a file |
| Subagent denied (pinned) | Report and stop |
| Subagent denied (automatic) | Try the other agent once, then `unrouted:` |
| No result yet | End the turn; relay when the background result arrives |
| Subagent appears stuck | Check its session status before declaring no advice received |
| Operator asks to "just answer" | Answer directly with an `unrouted:` label |
| No prior route for `--escalate` | Route normally; at frontier, raise effort instead |

Score rubric, tier definitions, and examples: `references/routing.md`.
Calibrating the model policy on this machine: `references/calibration.md`.
