# Cost-aware routing table

Principle: run the **cheap, fast executor** in the main loop; spend on the
**best-fit model only as a specialist or advisor** at decision points.

## Active routes (smoke-tested 2026-12-06)

Every model ID below answered one real request on 2026-12-06
(`opencode run -m <id> "Reply with exactly the word OK"`). The paid
`opencode/*` and `opencode-go/*` IDs this table used before are not enabled for
this workspace, so any ID missing from `opencode models` fails with
`Model unavailable`.

### Executor tier (the main loop)

| Role | Model |
| --- | --- |
| `build` / `plan` / default | `ollama-cloud/deepseek-v4.1-flash` |
| zero-cost fallback (rate-limited) | `opencode/deepseek-v4.1-flash-free` |
| `explore` (search only) | `ollama-cloud/deepseek-v4.1-flash` |
| `lead` / `general` (background) | `ollama-cloud/deepseek-v4.1-flash#high` |
| `docs` | `ollama-cloud/deepseek-v4.1-flash#high` |
| `tester` / `refactorer` / `devops` / `frontend` | `ollama-cloud/kimi-k3.1-pro#high` |
| `debugger` / `data` | `ollama-cloud/kimi-k3.1-pro#high` |
| `architect` | `google/gemini-4-neon#xhigh` |
| `reviewer` / `security` | `ollama-cloud/kimi-k3.1-pro#high` |
| `researcher` | `google/gemini-4-neon#high` |

### Advisor seat by task (the "best suited" model)

| Task / checkpoint | subagent `model` override |
| --- | --- |
| Architecture, design, irreversible forks | `ollama-cloud/kimi-k3.1-pro#high` |
| Code review, correctness, security, debugging | `ollama-cloud/kimi-k3.1-pro#high` |
| Data / SQL / migrations | `ollama-cloud/kimi-k3.1-pro#high` |
| Research, docs, long context | `ollama-cloud/kimi-k3.1-pro#high` |
| Cheap second opinion / panel filler | `ollama-cloud/kimi-k3.1-pro#high` |

Every advisor seat is one vendor, Moonshot. `google/gemini-4-neon` answered a
one-line request on 2026-12-06, but the same day `#xhigh` and `#high` each
failed a real advisor request with "Requests ending with a model turn are not
supported", so it is not an advisor seat. It still serves the `architect` and
`researcher` agents above.

Rule: never pick an advisor from the **executor's own vendor**. The default
executor is DeepSeek, so every seat above is orthogonal. If a seat's model fails
at launch, report that seat as unavailable; do not silently reroute it to
another vendor. A panel needs two vendors, so with one working vendor report
"two-vendor panel unavailable" instead of launching two seats from the same
vendor.

## Preferred routes (restore when funded)

These are the original routes. `opencode/*` needs credits on the OpenCode
Console workspace and `opencode-go/*` needs unused OpenCode Go quota. Re-run
the smoke test before restoring any of them.

| Role | Preferred model |
| --- | --- |
| `build` / `plan` / default | `opencode/deepseek-v4.1-flash` |
| `explore` | `opencode-go/hy4-flash#high` |
| `lead` / `general` / `docs` | `opencode/deepseek-v4.1-flash#high` |
| `tester` / `refactorer` / `devops` / `frontend` | `opencode/claude-sonnet-5-5#high` |
| `debugger` / `data` | `opencode/gpt-6.2-sol#high` |
| `architect` | `opencode/claude-fable-5-2#high` |
| `reviewer` / `security` | `opencode/gpt-6.2-astra#high` |
| Architecture seat | `opencode/claude-fable-5-2#xhigh` |
| Review, security and data seats | `opencode/gpt-6.2-astra#xhigh` |
| Image generation (`experimental.image_generate`) | `opencode/gpt-image-2.5-sunburst` |

`gemini-4-neon` and `kimi-k3.1-pro` keep their model; only the provider changed.
The image model is untested, because a test generates a paid image, so it is not
pinned: OpenCode picks an image model automatically when none is set.

## Escalation ladder

1. Stay on the cheap executor while it is converging.
2. Same bug after **2 distinct fix attempts** -> consult the task's advisor, or
   switch the session model to `ollama-cloud/kimi-k3.1-pro#high`.
3. High-stakes change (migration, auth, crypto, permission boundary, public
   contract, 3+ modules) -> consult the mapped advisor **before** edits and a
   fresh one **after** (V3+ `PLAN` / `DONE`).
4. Irreversible or ambiguous fork -> `advisor` panel: two `advisor` children with
   model overrides from different vendors. With one working vendor the panel
   is unavailable; say so instead of using two seats from the same vendor.

## Cost intuition

- DeepSeek V4.1 Flash is far cheaper per token than the frontier models the
  preferred routes name.
- The expensive models pay off only when they are consulted a couple of times per
  task (the advisor strategy), not as the loop that runs every turn.
