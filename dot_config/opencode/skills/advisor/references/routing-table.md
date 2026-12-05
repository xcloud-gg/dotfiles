# Cost-aware routing table

Principle: run the **cheap, fast executor** in the main loop; spend on the
**best-fit model only as a specialist or advisor** at decision points. All
executors below scored 7/7 on the 7-task coding battery (see
`/tmp/opencode/eval_models.py`), so correctness is not the differentiator —
price, latency, and context are.

## Executor tier (the main loop)

| Role | Model | $ in/out per MTok | Why |
| --- | --- | --- | --- |
| `build` / `plan` / default | `opencode/deepseek-v4.1-flash` | 0.12 / 0.48 | 7/7, fast, 200k ctx |
| zero-cost fallback | `opencode/deepseek-v4.1-flash-free` | 0 / 0 | 7/7, rate-limited |
| `explore` (search only) | `opencode-go/hy4-flash#high` | 0.07 / 0.281 | 7/7, cheapest |
| `lead` (orchestrator) | `opencode/deepseek-v4.1-flash#high` | 0.12 / 0.48 | delegates; no need for frontier |
| `general` (background) | `opencode/deepseek-v4.1-flash#high` | 0.12 / 0.48 | 7/7 |
| `docs` | `opencode/deepseek-v4.1-flash#high` | 0.12 / 0.48 | low-risk writing |
| `tester` / `refactorer` / `devops` | `opencode/claude-sonnet-5-5#high` | 2 / 10 | 7/7, ~2s, good tool loops |
| `debugger` / `data` | `opencode/gpt-6.2-sol#high` | 2 / 10 | 7/7, strong reasoning at low cost |
| `frontend` | `opencode/claude-sonnet-5-5#high` | 2 / 10 | fast, good UI code |
| `architect` | `opencode/claude-fable-5-2#high` | 8 / 40 | design quality matters most |
| `reviewer` / `security` | `opencode/gpt-6.2-astra#high` | 8 / 40 | adversarial, orthogonal |

## Advisor seat by task (the "best suited" model)

| Task / checkpoint | subagent `model` override | Why |
| --- | --- | --- |
| Architecture, design, irreversible forks | `opencode/claude-fable-5-2#xhigh` | strongest planning |
| Code review, correctness, security, debugging | `opencode/gpt-6.2-astra#xhigh` | adversarial, orthogonal |
| Data / SQL / migrations | `opencode/gpt-6.2-astra#xhigh` | correctness |
| Research, docs, long context | `opencode/gemini-4-neon#high` | long-context + docs |
| Cheap second opinion / panel filler | `opencode/kimi-k3.1-pro#high` | 7/7 at $2/$10 |

Rule: never pick an advisor from the **executor's own vendor**. The default
executor is DeepSeek, so every seat above is orthogonal.

## Escalation ladder

1. Stay on the cheap executor while it is converging.
2. Same bug after **2 distinct fix attempts** -> consult the task's advisor, or
   switch the session model to `gpt-6.2-sol#high` / `claude-sonnet-5-5#high`.
3. High-stakes change (migration, auth, crypto, permission boundary, public
   contract, 3+ modules) -> consult the mapped advisor **before** edits and a
   fresh one **after** (V3+ `PLAN` / `DONE`).
4. Irreversible or ambiguous fork -> `advisor` panel: two `advisor` children with
   model overrides from different vendors (e.g. fable + astra).

## Cost intuition

- DeepSeek V4.1 Flash is ~**66x** cheaper on input and ~**83x** cheaper on output
  than Fable 5.2 / GPT-6.2 Astra.
- The expensive models pay off only when they are consulted a couple of times per
  task (the advisor strategy), not as the loop that runs every turn.
