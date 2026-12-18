---
name: Jev Systems
description: Use when adding TypeSafe Jev (System One) judgment systems to project code, producing typed-question integrations where Jev supplies calibrated judgments and code makes the decisions, so integrations stay testable, auditable, and secret-safe.
---

# Jev Systems

Workspace integration patterns for TypeSafe's **Jev** (System One decision model): typed questions over state you supply, answered as calibrated probabilities your code acts on.

Doctrine (state design, question wording, criteria, confidence, cookbooks) lives in the global **typesafe-ai** skill — call `skill({ id: "typesafe-ai" })` first. Live docs are the source of truth for request syntax and SDK shapes: start at https://docs.typesafe.ai/llms.txt (append `.md` to a page path for Markdown) and fetch the relevant pages *before* writing request code.

## Verified SDK shape (checked 2026-12-13 against docs.typesafe.ai)

- Install: `uv add typesafe-sdk` (extras: `http2`, `pil`, `zstd`).
- Clients: `AsyncTypeSafeClient` (async) / `TypeSafeClient` (sync), context-manager style: `async with AsyncTypeSafeClient() as client:`.
- One request: `await client.system_one(state={...}, questions={"<id>": Noul(instructions="...") | Choice(instructions="...", criteria={option: description}) | Score(instructions="...", criteria=[level, ...])})`.
- Answers: `response.answers["<id>"]` → `.noul` (0–1 yes-probability), `.choice` + `.probabilities` + `.confidence`, `.score` (position; can fall between levels) + `.probabilities` + `.confidence`.
- Auth: `TYPESAFE_API_KEY` environment variable. Questions in one request are evaluated in parallel against the same state and are independent of each other.

## Architecture rules for this workspace

1. **Adapter isolation.** Wrap the SDK in a single adapter module per project (e.g., `app/jev_adapter.py`). Import `typesafe_sdk` lazily inside a factory function — never top-level — so the app boots and the test suite runs with the SDK absent or keyless. Read the key from env/secret at call time only; never log it, never put it in state, never commit it.
2. **One question-wording module.** All question IDs, instructions, criteria, score levels, weights, and thresholds live in one module (e.g., `app/jev_questions.py`). That module is what gets audited and tuned; keep wording plain (typesafe-ai: no preambles, one judgment per question, ask the null case separately).
3. **Judgments in Jev, decisions in code.** Jev returns typed probabilities; code normalizes (`score / max_level`), weights dimensions, thresholds (Noul ≈ 0.7 yes / ≈ 0.3 no as starting points; the band between is its own truth-table row → escalate), and combines answers into the action. Never ask Jev "what should the app do".
4. **API failures are errors, not answers.** A failed call surfaces as an error — never as a low probability or a "no".
5. **Mocked tests by default.** Unit tests inject a fake client returning canned typed answers; zero network. Must-cover: weighting math, threshold bands including the unsettled band, the escalation trigger, and keyless/lazy-import behavior.
6. **Live probing is opt-in.** Real API calls need explicit operator permission, a disclosed budget, and disclosure of what data is sent (flag personal/private data). Keep each case's exact request payload for reruns; compare wording variants as separate questions in one request over the same state.

## Choosing a starting pattern

From the docs' cookbooks index: composite scoring (multi-dimension audits with code-side weights), verify-and-escalate / citation checks (verify claims against evidence; low confidence goes to review), guardrails screen (Noul screening in/out), function calling (route and fill arguments). Match the pattern to the decision's truth table before writing questions — typesafe-ai workflow step 1.

## Verify and report

Report: question types + weights + thresholds used; mocked-test results; live cases run (or "not run — no key/permission"); redacted request shapes; and unresolved weak spots from the docs' model-jaggedness page.