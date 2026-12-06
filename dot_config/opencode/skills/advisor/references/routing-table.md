# Cost-aware routing table

Principle: run the **cheap, fast executor** in the main loop; spend on the
**best-fit model only as a specialist or advisor** at decision points.

## Active routes (smoke-tested 2026-12-06)

Every model ID below answered one real request on 2026-12-06
(`opencode run -m <id> "Reply with exactly the word OK"`). Ollama Cloud reached
its monthly usage limit that day, so the active routes moved to the free OpenCode
models; the paid `opencode/*` and `opencode-go/*` IDs in the preferred section
are not enabled for this workspace. Any ID missing from `opencode models` fails
with `Model unavailable`.

### Executor tier (the main loop)

| Role | Model |
| --- | --- |
| `build` / `plan` / default | `opencode/deepseek-v4.1-flash-free` |
| `explore` (search only) | `opencode/deepseek-v4.1-flash-free` |
| `lead` / `general` (background) | `opencode/deepseek-v4.1-flash-free` |
| `docs` | `opencode/deepseek-v4.1-flash-free` |
| `tester` / `refactorer` / `devops` / `frontend` | `opencode/nemotron-3.5-super-vl-free` |
| `debugger` / `data` | `opencode/nemotron-3.5-super-vl-free` |
| `architect` | `opencode/tinsel-alpha-free` |
| `reviewer` / `security` | `opencode/nemotron-3.5-super-vl-free` |
| `researcher` | `opencode/subq-savant-1.4-free` |

### Advisor seat by task (the "best suited" model)

| Task / checkpoint | subagent `model` override |
| --- | --- |
| Architecture, design, irreversible forks | `opencode/tinsel-alpha-free` |
| Code review, correctness, security, debugging | `opencode/nemotron-3.5-super-vl-free` |
| Data / SQL / migrations | `opencode/nemotron-3.5-super-vl-free` |
| Research, docs, long context | `opencode/subq-savant-1.4-free` |
| Cheap second opinion / panel filler | `google/gemini-3-flash-preview` |

Tinsel Alpha Free is the default seat: a stealth frontier-class reasoning model
at maximum effort, with a 1M context and a 524288 output limit. It counts hidden
reasoning against the output budget; V2 takes the limit from the model catalog,
so do not lower `limit.output` below 32768.

Nemotron 3.5 Super VL Free is the repository/agentic seat: NVIDIA's 120B MoE
(12B active), mid-trained on repository histories, PR/issue pairs, CI logs, and
agent trajectories. Use it for diffs, infrastructure configs, and multi-step
plans. SubQ Savant 1.4 Free is the librarian seat, with a 4.2M context for large
logs and docs. Gemini 3 Flash Preview is the fast, cheap, multimodal seat.

All four answered a real request on 2026-12-06. The default executor is
DeepSeek, so every seat above is a different vendor. A panel should pair one
`opencode/*` seat with `google/gemini-3-flash-preview` to keep two vendors.

Rule: never pick an advisor from the **executor's own vendor**. If a seat's model
fails at launch, report that seat as unavailable; do not silently reroute it to
another vendor. A panel needs two vendors, so with one working vendor report
"two-vendor panel unavailable" instead of launching two seats from the same
vendor.

## Preferred routes (restore when funded)

These are the original routes. The paid `opencode/*` IDs below need credits on
the OpenCode Console workspace and `opencode-go/*` needs unused OpenCode Go
quota; the `-free` IDs in the active table do not. Re-run the smoke test before
restoring any of them.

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

The paid routes above are the original plan and need credits. The image model is
untested, because a test generates a paid image, so it is not pinned: OpenCode
picks an image model automatically when none is set.

## Escalation ladder

1. Stay on the cheap executor while it is converging.
2. Same bug after **2 distinct fix attempts** -> consult the task's advisor, or
   switch the session model to `opencode/nemotron-3.5-super-vl-free`.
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
