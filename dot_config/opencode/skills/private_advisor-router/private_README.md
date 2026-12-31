# advisor

An OpenCode V2 skill that routes a request to the best-suited model and returns
that model's answer.

## Install

Already installed globally at:

```text
~/.config/opencode/skills/advisor-router/
├── SKILL.md
└── references/
    ├── model-policy.json
    ├── routing.md
    └── calibration.md
```

If `@advisor-router` is not recognized, run `/reload` in OpenCode. The skill sets
`opencode/autoinvoke: false`, so the model will not fire it on its own — you
invoke it deliberately with `@advisor-router`.

## Use

| Invocation | Effect |
| --- | --- |
| `@advisor-router <request>` | Route a new message |
| `@advisor-router` | Route the message you just sent |
| `@advisor-router` in a reply | Route the replied-to message |
| `@advisor-router continue` | Follow up on the same routed thread |
| `@advisor-router --tier frontier <request>` | Floor the tier |
| `@advisor-router --model opencode/muse-ember-1.1-free#max <request>` | Pin the model exactly |
| `@advisor-router --effort high <request>` | Pin the reasoning variant |
| `@advisor-router --agent explore <request>` | Pin the subagent type |
| `@advisor-router --vision <request>` | Force a vision-capable model |
| `@advisor-router --escalate <request>` | One tier above the last route |
| `@advisor-router --dry-run <request>` | Show the routing decision only |
| `@advisor-router --quiet <request>` | Hide the working line and router header |

## How it works

1. Scores the request on six signals (verification difficulty, reasoning depth,
   ambiguity, cost of error, context load, novelty).
2. Buckets it into `fast`, `balanced`, or `frontier`; rounds up when unsure.
3. Picks the first available model for that tier from
   `references/model-policy.json`, after filtering by any hard capability
   (vision, long context, large output), and chooses an effort variant the
   model actually supports.
4. Sends a self-contained brief to that model as a background subagent.
5. Relays the answer with a one-line `advisor → model · tier/effort` header.

## Important limitation

An OpenCode skill cannot change the model of the running session. "Sending the
message to the best model" is implemented as a **delegation**: the chosen model
answers in a subagent, and the current session relays it. Subagents start with
fresh context, so the skill passes a summarized context packet, not the whole
transcript. A true mid-session model handoff would need a plugin, not a skill.

## Tuning

Edit `references/model-policy.json` to reorder models, add providers, or add a
blocklist. The file records each model's context window, output limit, and input
modalities from `models.dev`, so capability filters are grounded rather than
guessed. Recalibrate with the probe battery in `references/calibration.md`
whenever models change. All models currently available here report zero cost,
so routing is capability-based; if you add a paid provider, the skill asks
before using it.
