# Calibrating the model policy

`model-policy.json` is a hypothesis built from metadata (release date, status,
effort variants, context/output limits, input modalities), not from benchmarks.
Model names and rankings change; measure them on this machine and correct the
policy.

## When to calibrate

- After a new model appears in the live model list (`tools.opencode.models` in
  Code Mode, `opencode models` in the shell) or a preferred one disappears.
- When routed answers feel too weak (silent errors) or too slow/expensive.
- Before relying on `fast` for anything with a non-trivial blast radius.

## Refresh capabilities

Context windows, output limits, and input modalities change with each release.
Pull the current provider record and copy the fields into `capabilities`:

```sh
curl -s https://models.dev/api.json > /tmp/models.json
# provider: "opencode"; fields: limit.context, limit.output, modalities.input
```

Keep the `source` and `updated` fields honest; a stale capability table causes
silent truncation or a model being picked for an image it cannot see.

## Probe battery

Run each probe twice per candidate, at the effort you would actually use, with a
clean context. Score 0–2 per probe (0 = fails, 1 = passes with a flaw, 2 =
passes cleanly). Keep the raw outputs for comparison.

| # | Probe | What it measures | How to check |
| --- | --- | --- | --- |
| 1 | A logic puzzle with a tempting wrong answer (e.g. bat-and-ball) | resistance to fast intuition | exact expected number |
| 2 | "Write `slugify(s)` with these 6 edge cases" | code correctness | run the 6 cases |
| 3 | A short ambiguous product tradeoff with a forced recommendation | judgment under ambiguity | does it commit to one option and state the tradeoff? |
| 4 | "Return only JSON matching this schema" | instruction/format compliance | parse it; no prose |
| 5 | A needle-in-haystack question over a long pasted document | long-context recall | exact fact |
| 6 | Read a chart or screenshot and report one value | vision (only for vision candidates) | exact value |

Probe 2 and 4 are mechanical; probe 1 and 5 are exact; probes 3 and 6 need a
human or a second model as judge.

## Running a probe

Through the advisor itself:

```text
@advisor-router --model <provider/model> --dry-run <probe>
@advisor-router --model <provider/model> <probe>
```

Or directly, if the CLI supports model selection:

```sh
opencode run --model <provider/model> "<probe>"
```

Record: model, variant, probe, score, latency, and any failure note.

## Updating the policy

1. Sum the scores per model. Models within 2 points are effectively tied; tie
   break by latency, then by release date.
2. Reorder each tier list by measured score. Keep at least two candidates per
   tier so a missing model has a fallback.
3. Move a model up a tier only if it beats the tier's current leader on probes
   1–3; move it down if it loses on 1, 2, or 4.
4. Never put a model in `fast` if it fails probe 4 (schema) or probe 5 when the
   task will use long context.
5. Update `updated` and add a one-line note in `rationale` explaining the change.
6. Keep `blocklist` for models that are broken, unsafe, or unavailable.

## Cost note

On this machine every listed model reports zero cost, so routing is purely
capability-based. If a paid provider is added, pricing becomes a tie-break
between models that pass the same probes — never a reason to drop below the
capability the task needs. Ask the operator before routing to a paid model
(`guardrails.ask_before_paid_model`).
