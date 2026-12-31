# Routing rubric

The router spends the *least* capability that can still be verified to succeed.
This file is the long form of steps 2–3 in `SKILL.md`.

## Principles

1. **Classify on task shape, never on prompt length or topic.** "Prove this
   lemma" is short and hard; "reformat this 40K-token dump" is long and trivial.
2. **Cheap models where errors are loud; strong models where errors are silent.**
   A schema violation or failing test is cheap to catch. A plausible-but-wrong
   architecture decision is not.
3. **Route up when unsure.** One extra tier is cheaper than a rework loop, a
   retry cascade, or a silently wrong answer.
4. **Route at boundaries, not mid-thread.** Switching models mid-conversation
   loses prompt-cache reuse and causes tone/format drift. Keep a routed thread
   on one model until the task changes.
5. **The router must stay cheap.** Do not solve the task to classify it. Read
   the request's structure and stop.

## The six signals

Score each 0, 1, or 2; sum 0–12.

### 1. Verification difficulty

| Score | Looks like |
| --- | --- |
| 0 | Compiler, tests, schema, enum, or a deterministic checker decides correctness |
| 1 | A reviewer can check it quickly against clear criteria |
| 2 | Correctness is a judgment call: strategy, design, writing quality, research synthesis |

### 2. Reasoning depth

| Score | Looks like |
| --- | --- |
| 0 | Lookup, extract, transform, classify, reformat (0–2 dependent steps) |
| 1 | A short chain (3–5 steps) with a clear procedure |
| 2 | Many dependent steps, proofs, planning, or debugging where each error compounds |

### 3. Ambiguity

| Score | Looks like |
| --- | --- |
| 0 | Inputs, outputs, and constraints are fully specified |
| 1 | One or two minor choices are left to the model |
| 2 | Underspecified, conflicting constraints, or a judgment call about *what* to build |

### 4. Cost of error

| Score | Looks like |
| --- | --- |
| 0 | Loud (tests/format fail) and reversible (edit, local file) |
| 1 | Quiet but recoverable (a wrong summary, a suboptimal draft) |
| 2 | Silent and expensive, or irreversible/outward-facing (send, delete, deploy, pay, migrate) |

### 5. Context load

| Score | Looks like |
| --- | --- |
| 0 | Short prompt, no tools, one file |
| 1 | Several files or a moderate document |
| 2 | Large context (>~60K tokens), an agent/tool loop, or many files to reconcile |

### 6. Novelty

| Score | Looks like |
| --- | --- |
| 0 | Known pattern, template, or repeated task |
| 1 | A familiar pattern applied in a new place |
| 2 | New design, unfamiliar domain, no precedent in the repo |

## Buckets, floors, and precedence

| Sum | Tier | Default effort |
| --- | --- | --- |
| 0–3 | fast | low |
| 4–7 | balanced | medium |
| 8–12 | frontier | high |

Clamp the sum at 12. When genuinely unsure, add 2 (still clamped) and re-bucket.
Do not apply uncertainty twice.

Floors that may only raise the tier:

- Ambiguity 2 → at least balanced.
- Cost of error 2 → at least balanced; frontier when the action is hard to undo.
- Tools or a multi-step loop → not fast.
- Vision/audio/video/PDF input → the `vision` list.
- Long context → a `long_context` model that fits the input.
- Output over ~64K tokens → a model with a large output limit.

Precedence, highest first:

1. `--model` — exact pin, no substitution. `--effort` overrides a `#variant`
   suffix if both are given. Stop and ask if the pin cannot handle the input.
2. `--effort` — exact; it must exist on the chosen model.
3. `--tier` — a floor; ignored, with disclosure, when `--model` is set.
4. `--vision` — adds the vision requirement.
5. Hard requirements and floors above.
6. The six-signal score.
7. Uncertainty adjustment.
8. `--escalate` — automatic routing only; ignored, with disclosure, under
   `--model` or `--tier`.

`--agent` never affects model routing. A pin that cannot be honored stops and
asks; an overridden flag is disclosed. Nothing degrades silently.

## Tier definitions

| Tier | Use for | Do not use for |
| --- | --- | --- |
| **fast** | classification, extraction into a fixed schema, reformatting, short summaries, file/doc lookup, triage, simple edits | multi-step debugging, design, anything irreversible |
| **balanced** | everyday code generation and review, routine debugging, refactors within known patterns, data analysis, content with nuance, normal agentic tool use | novel architecture, high-stakes or silent-error decisions |
| **frontier** | architecture, hard debugging, security review, deep research and synthesis, ambiguous or novel problems, long-horizon work, judging other models' output | bulk mechanical work where a cheaper model is verifiable |

## Capability requirements

Check these before tier rank; a capable model at a lower tier beats a
higher-ranked model that cannot hold the input.

| Requirement | Check |
| --- | --- |
| Image / audio / video / PDF input | the model's input modalities include it |
| Long context | `context ≥ 1.5 × estimated input`; window size is a filter, not a ranking |
| Large output | output limit exceeds the requested deliverable |
| Tool use | the model supports tool calls (all candidates here do) |

The policy records these per model, sourced from `models.dev` on 2026-12-11.
Re-check them when the model list changes.

## Effort variants

Use the model's live `variants` list; never request a variant it doesn't have.

| Target | Meaning |
| --- | --- |
| `low` | terse, few tool calls, high volume |
| `medium` | cost-aware agentic work |
| `high` | default for difficult reasoning |
| `xhigh` / `max` | frontier problems only; diminishing returns and overthinking on routine work |

Resolution against live variants:

- No variants listed → omit the variant entirely.
- fast → largest variant at or below the target; if none, the smallest.
- balanced / frontier → smallest variant at or above the target; if none, the
  largest.

Examples: target `medium` on `[low, high, max]` → `high`; target `low` on
`[none, high]` → `none`; target `high` on `[low, high, max]` → `high`.

## Escalation and de-escalation

The budget is **three delegations per request**: initial, one retry, one
escalation. Then stop and report.

1. Attempt 1 at the chosen tier and effort.
2. Result empty, off-topic, or failing a verification check → retry once on the
   same model with a tighter brief. A plan-only result counts as a failure only
   when the request asked for an answer or implementation.
3. Still bad, or the model says it lacks the capability → escalate one tier at
   the same effort target. At frontier, raise the effort toward `max` instead;
   if already at `max`, stop.
4. Still bad → stop and report the blocker with the evidence gathered. Do not
   loop.

De-escalate only between *requests*, never mid-thread. A follow-up that is
purely mechanical (rename, reformat, extract) may go a tier lower.

## Multi-turn behavior

- **Sticky by default.** A follow-up in the same routed thread reuses the last
  model if it is still available. This preserves cache and voice.
- **Re-route** when the task type changes materially (a code fix becomes a
  product-strategy question), when the operator passes `--tier`/`--model`, or
  when `--escalate` is used.
- **Classify the increment, not the transcript.** A confirmation ("ok, go
  ahead") inherits the tier of the work it approves. A light opening message
  must not anchor a heavy later turn to `fast`.
- **Context packet.** A new request is a fresh context: summarize the prior
  turns that matter and say that you summarized. A follow-up to the same
  consultation may resume its `sessionID` instead. Do not paste the transcript.
- **No duplicate work.** If the request was already routed and answered, reuse
  that answer instead of delegating again on unchanged evidence.

## Worked examples

| Request | Score | Tier | Why |
| --- | --- | --- | --- |
| "Rename `getUser` to `fetchUser` across the repo" | 0+1+0+0+1+0 = 2 | fast → balanced | the tools/multi-file override raises it |
| "Why does this test flake one run in twenty?" | 2+2+2+1+2+1 = 10 | frontier | silent error, many dependent steps, unfamiliar cause |
| "Summarize this 80K-token design doc" | 1+0+0+1+2+0 = 4 | balanced | length is context load; needs a long-context model |
| "Which chart trend is higher in this screenshot?" | vision override | vision | text-only models cannot see the image |
| "Rewrite this commit message" | 0+0+0+0+0+0 = 0 | fast | fully verifiable, reversible |
| "Fix the failing test in `utils.py`" | 1+1+1+1+1+0 = 5 | balanced | bounded debug with a clear verifier |
| "Design the migration plan for our billing system" | 2+2+2+2+2+2 = 12 | frontier | irreversible, ambiguous, novel |
