# Cost-aware routing table

Principle: run the **cheap, fast executor** in the main loop; spend on the
**best-fit cross-vendor model only as a specialist or advisor** at decision
points.

## Active routes (smoke-tested 2026-12-09)

Every model ID in the tables below answered one real request on 2026-12-09
(`~/.local/share/chezmoi/tests/models-smoke.sh` → `~/.local/share/chezmoi/tests/models-smoke.txt`). Any ID missing from
`opencode models` fails with `Model unavailable`. Catalog presence is not a
funding check: re-verify funding before relying on a route. `openai/gpt-6.3-astra`
was smoke-tested OK on 2026-12-18; `openrouter/anthropic/claude-opus-5.6` was
added 2026-12-31 as an explicit-only seat and still needs a funding smoke test.

Funding status 2026-12-31 (smoke-tested today; supersedes the notes below where
they conflict): DOWN — `console-deepseek/deepseek-flash` and
`console-deepseek/deepseek-v4-pro` (Insufficient Balance), `google/gemini-4-neon`
(prepay credits depleted), `opencode/subq-savant-1.4-free` (Model unavailable),
`opencode-go/*` (balance empty). VERIFIED FUNDED today — `openai/gpt-6.2-astra`,
`openai/gpt-6.3-astra`, `openrouter/anthropic/claude-opus-5.5`,
`openrouter/anthropic/claude-fable-5.2`, `opencode/nemotron-3.5-lightning-free`,
`opencode/muse-ember-1.1-free`, `opencode/iceman-free`, `opencode/flint-v1.1-free`,
`opencode/deepseek-v4.1-flash-free`. Auto-routing: treat DOWN routes as unfunded
and step ladders down to verified funded seats (host config re-pinned 2026-12-31:
executor tier -> `opencode/nemotron-3.5-lightning-free`, advisor default ->
`openai/gpt-6.3-astra`, research/troubleshoot -> `opencode/muse-ember-1.1-free`).

Exhausted / unfunded as of 2026-12-09 (do not pin or auto-route):
`opencode/deepseek-v4.1-flash-free`, `opencode/nemotron-3.5-super-vl-free`,
`opencode/hy4-flash-free`, `opencode/mimo-v2.6-flash-free` (free usage limit
reached); `opencode/tidepool-alpha-free`, `opencode/flint-40b-free` (upstream
unavailable — `Model unavailable` on the 2026-12-11 smoke test); `opencode-go/*`
(balance empty); `console-anthropic/*` (credits too low); `console-openai/*` and
`console-google/*` (invalid API keys); `console-hugging-face/*` (pre-paid
credits required).

Funded addition (smoke-tested 2026-12-11, `Reply with exactly the word OK` ->
`OK`): `openai/gpt-6.2-astra` — the **direct `openai/*` prefix**, distinct from
the invalid `console-openai/*`. Frontier OpenAI route, billed like
`google/gemini-4-neon`. Under the frontier-first policy it leads the **code
review / correctness / security / debugging** ladder and the secondary-panel
ladder, and is the data/SQL frontier alternate. Vendor family `openai`;
architecture/design and research lead with `google/gemini-4-neon`; data/SQL
leads with `console-deepseek/deepseek-v4-pro` (benchmark 9.5/10, 2026-12-11).

Funded additions (smoke-tested 2026-12-11, `OK`): the **`openrouter/anthropic/*`**
Claude routes — distinct from the unfunded `console-anthropic/*`. They route
through the `openrouter` provider (the executor's own) but are vendor family
`anthropic`, so they stay cross-vendor from a Qwen executor. `claude-fable-5.2`
scores **65, #1 of 105** on the AA Intelligence Index (the strongest reasoner
available) but is the costliest ($26.54/task, slowest, 274k-token verbosity) —
**explicit-only** (`@advisor fable`), never an auto-ladder lead. `claude-opus-5.5`
scores 59 (#10), below gemini/gpt (62), but leads agentic knowledge work
(AA-Briefcase 1792) and agentic SWE (FrontierCode-AA 46.9%) — so it leads the
code review / correctness / security / debugging ladder. `claude-opus-5.6` is
available on the same `openrouter/anthropic/*` route (explicit alias `opus 5.6`)
but is not yet smoke-tested for funding, so `claude-opus-5.5` stays the ladder
lead and the generic `opus` alias until a smoke test passes.

### Executor & specialist tier (pinned in `opencode.jsonc` and `agents/*.md`)

| Role | Model | Vendor family |
| --- | --- | --- |
| `build` / `plan` / default | `console-deepseek/deepseek-flash` | `deepseek` |
| `explore` (search only) | `console-deepseek/deepseek-flash` | `deepseek` |
| `lead` / `general` (background) | `console-deepseek/deepseek-flash` | `deepseek` |
| `docs` | `console-deepseek/deepseek-flash` | `deepseek` |
| `tester` / `refactorer` / `devops` / `frontend` | `opencode/nemotron-3.5-lightning-free` | `nvidia` |
| `debugger` / `data` | `opencode/nemotron-3.5-lightning-free` | `nvidia` |
| `reviewer` / `security` | `opencode/nemotron-3.5-lightning-free` | `nvidia` |
| `architect` / `designer` | `opencode/muse-ember-1.1-free` | `muse` |
| `researcher` | `opencode/subq-savant-1.4-free` | `subq` |

### Advisor seat ladders (auto-selected by task, excluding live executor vendor)

Ladders are ordered **frontier-first** (operator policy, 2026-12-11): the best
billed frontier model leads each task, and the free `$0` seats are the fallback
only when frontier quota/funding is exhausted. Filter each ladder by removing
any seat whose **vendor family** matches the current session's live executor
model, then pick the first remaining funded seat. For `PANEL` (explicit
opt-in), pick the top two funded seats from **distinct** non-executor vendor
families.

| Task / checkpoint | Preference ladder — FRONTIER first, then best free (first non-executor funded seat wins) |
| --- | --- |
| Architecture, design, irreversible forks | `google/gemini-4-neon` → `opencode/muse-ember-1.1-free` → `opencode/nemotron-3.5-lightning-free` |
| Code review, correctness, security, debugging | `openrouter/anthropic/claude-opus-5.5` → `openai/gpt-6.3-astra` → `opencode/nemotron-3.5-lightning-free` → `opencode/iceman-free` |
| Data / SQL / migrations | `console-deepseek/deepseek-v4-pro` → `openai/gpt-6.3-astra` → `opencode/nemotron-3.5-lightning-free` |
| Research, docs, long context | `google/gemini-4-neon` → `opencode/subq-savant-1.4-free` → `opencode/muse-ember-1.1-free` |
| Secondary panel / fallback alternates | `openai/gpt-6.3-astra` → `google/gemini-4-neon` → `console-deepseek/deepseek-v4-pro` → `opencode/muse-ember-1.1-free` → `opencode/iceman-free` |

### Friendly-name aliases & vendor families (for `@advisor <model>` / `/advisor <model>`)

Normalise operator input lowercase and ignore punctuation/hyphens before
matching. If no alias matches, query `tools.opencode.models` and prefer funded
providers in order: `google/*` (never `console-google/*`), funded `openai/*`
(never `console-openai/*`), funded `opencode/*`, `console-deepseek/*`.

| Friendly aliases | Canonical model ID | Vendor family | Billing / notes |
| --- | --- | --- | --- |
| `gemini`, `gemini 4 neon`, `neon` | `google/gemini-4-neon` | `google` | Billed (`$3/$15` per M tokens); default advisor seat |
| `nemotron`, `nemotron lightning`, `lightning` | `opencode/nemotron-3.5-lightning-free` | `nvidia` | Free (funded); NVIDIA 30B MoE (3B active) repo/agentic seat |
| `muse`, `muse ember`, `ember` | `opencode/muse-ember-1.1-free` | `muse` | Free (funded); architecture & non-Google panel seat |
| `subq`, `savant`, `subq savant` | `opencode/subq-savant-1.4-free` | `subq` | Free (funded); 4.2M context librarian seat |
| `deepseek pro`, `deepseek v4 pro`, `v4 pro` | `console-deepseek/deepseek-v4-pro` | `deepseek` | Funded; eligible only when executor vendor ≠ `deepseek` |
| `deepseek`, `deepseek flash` | `console-deepseek/deepseek-flash` | `deepseek` | Funded; cheap executor tier, eligible only when executor ≠ `deepseek` |
| `flint`, `flint 40b` | `opencode/flint-40b-free` | `flint` | **UNAVAILABLE** (`Model unavailable`, 2026-12-11) — do not route; alias kept for history only |
| `iceman` | `opencode/iceman-free` | `iceman` | Free (funded); uncharacterised fallback alternate |
| `gpt 6.2 astra`, `astra 6.2` | `openai/gpt-6.2-astra` | `openai` | Billed (frontier, funded 2026-12-11); frontier generalist (AA Index 62); previous default Astra route, kept for explicit reproducibility |
| `astra`, `gpt astra`, `gpt 6.3 astra`, `astra 6.3`, `gpt 6.3` | `openai/gpt-6.3-astra` | `openai` | Billed frontier, smoke-tested 2026-12-18 (`OK`); leads secondary panel, generic `astra` alias, and frontier alternates in code-review and data/SQL ladders |
| `fable`, `claude fable`, `fable 5.2` | `openrouter/anthropic/claude-fable-5.2` | `anthropic` | Billed (frontier, funded 2026-12-11); **AA Intelligence Index 65 — #1 of 105**, strongest reasoner; **explicit-only** (`@advisor fable`) for high-stakes — not auto-routed (costliest at $26.54/task, slowest, verbose) |
| `opus`, `claude opus`, `opus 5.5`, `claude opus 5.5` | `openrouter/anthropic/claude-opus-5.5` | `anthropic` | Billed (frontier, funded 2026-12-11); AA Index 59 (#10); leads agentic knowledge work (AA-Briefcase 1792) + agentic SWE (FrontierCode-AA 46.9%); leads code review / security / debugging ladder |
| `opus 5.6`, `claude opus 5.6` | `openrouter/anthropic/claude-opus-5.6` | `anthropic` | Billed catalog route added 2026-12-31; explicit-only pending funding smoke test — do not auto-route or promote above 5.5 until smoke passes |

### Cross-vendor & failure rules

- **Never pick an advisor from the live executor's own vendor family** (auto
  routing filters it out automatically). If the operator explicitly requests a
  same-vendor model (e.g. `@advisor gemini 4 neon` while running on
  `google/gemini-4-neon`), **warn and block by default** and suggest the top
  cross-vendor seat — allow only with explicit `force` (logged in the verdict
  report).
- **Never pair two seats from the same vendor family in a panel** (e.g. never
  two `google/*` seats); confirm
  distinct vendor families before pairing any two alternates. With fewer than
  two working non-executor vendors, report `"two-vendor panel unavailable"`.
- **Failure handling:** if an *explicit* seat fails at launch (quota, auth,
  unavailable), report it unavailable and suggest the nearest funded seat — do
  not silently reroute. If an *auto* seat fails at launch, you may report the
  failure and step down the pre-announced task ladder.

## Preferred routes (dated archive 2026-12-08; restore when funded)

These are the original routes. The paid `opencode/*` IDs below need credits on
the OpenCode Console workspace and `opencode-go/*` needs unused OpenCode Go
quota; the `-free` IDs in the active table do not. Re-run `~/.local/share/chezmoi/tests/models-smoke.sh`
before restoring any of them.

As of 2026-12-07 several IDs below no longer resolve under their listed prefix —
paid equivalents currently appear as `console-anthropic/*`, `console-openai/*`,
and `opencode-go/*`. Re-verify every ID against `opencode models` before
restoring. Operator decision (2026-12-07): OpenCode Go will not be topped up
for now. Funding check 2026-12-09: OpenCode Go balance is empty,
`console-anthropic/*` credits are too low, `console-openai/*` and
`console-google/*` keys are invalid, and `console-hugging-face/*` needs pre-paid
credits; of the console connections only `console-deepseek/*` answers.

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
2. Same bug after **2 distinct fix attempts** -> consult the task's auto-routed
   advisor (`/advisor`), or switch the session model to
   `opencode/nemotron-3.5-lightning-free` (or `console-deepseek/deepseek-v4-pro`).
3. High-stakes change (migration, auth, crypto, permission boundary, public
   contract, 3+ modules) -> consult the mapped advisor **before** edits and a
   fresh one **after** (V3+ `PLAN` / `DONE`).
4. Irreversible or ambiguous fork -> `/advisor panel`: two `advisor` children
   with model overrides from distinct non-executor vendor families.

## Cost intuition

- `console-deepseek/deepseek-flash` and the funded `-free` seats keep the main
  loop cheap; `google/gemini-4-neon` (`$3/$15` per M) and
  `console-deepseek/deepseek-v4-pro` pay off when consulted once or twice per
  task at high-leverage checkpoints rather than on every turn.
