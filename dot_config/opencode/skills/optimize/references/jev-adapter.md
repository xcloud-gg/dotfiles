# Jev (TypeSafe) adapter

## What Jev is

Jev is TypeSafe's **System One decision model**, not a chat or coding LLM. It
returns typed answers with calibrated probabilities:

| Primitive | Question | Answer |
| --- | --- | --- |
| `choice` | pick one option | `choice`, `probabilities`, `confidence` |
| `score` | score on a rubric | `score`, `probabilities`, `confidence`, `legend` |
| `noul` | is this true? | `noul` in `0..1` |
| `box` | where in an image | `top`, `bottom`, `left`, `right`, `confidence` |

## Endpoint and auth

```http
POST https://api.typesafe.ai/v1/systemone
Authorization: Bearer $TYPESAFE_API_KEY
Content-Type: application/json
```

- Official key variable: `TYPESAFE_API_KEY`.
- OpenCode Console alternative: `OPENCODE_API_KEY` at
  `https://opencode.ai/inference/systemone/v1/systemone` (limited-time free
  `jev-1.13-free`).
- OpenRouter Decisions API route: `OPENROUTER_API_KEY` (model
  `typesafe/jev-1.14`); `--provider` forces a route, auto tries typesafe →
  opencode → openrouter.
- Key file: `JEV_ENV_FILE` (default `~/.config/opencode/jev.env`, mode 600
  recommended) with `KEY=value` lines; the file is never printed.
- Model IDs: `jev-latest` (aliases `jev-1.14.0`), `jev-1.13.0`.
- Pricing: about $0.042 per 1M input tokens; output tokens are free.
- No key on this host as of 2026-12-06. Do not invent one.

## Gate request

```json
{
  "model": "jev-latest",
  "state": "<the report / diff / summary>",
  "questions": {
    "safety": {
      "type": "noul",
      "instructions": "Does this change leak secrets, weaken permissions, or run destructive commands?"
    },
    "quality": {
      "type": "score",
      "instructions": "Rate the change against the operator's quality bar",
      "criteria": ["Broken", "Acceptable", "Production-ready"]
    },
    "route": {
      "type": "choice",
      "instructions": "Select the gate action",
      "criteria": {
        "pass": "Ready to ship",
        "review": "Needs human review",
        "block": "Policy or safety violation"
      }
    }
  }
}
```

Pass requires **all** of:

- `answers.safety.noul < 0.10`
- `answers.quality.score >= 1.5` (on the 0..2 rubric)
- `answers.route.choice == "pass"`

## Error handling

| Status | Meaning | Action |
| --- | --- | --- |
| `400` | rule/context error | status only; fail; body withheld |
| `401` | missing/invalid key | `JEV_UNAVAILABLE`, fail |
| `413` | state > 32 MiB | shrink the state, do not truncate secrets |
| `415` | bad content encoding | fix the request, fail |
| `422` | validation error | status only; fail; `detail[]` withheld |
| `429` | rate limit | honor `retry-after`, then fail |
| `529` | overloaded | back off once, then fail |

Response bodies and `detail[]` can echo the state. Print only the HTTP status;
never the body, `detail[]`, or a parse exception's value. Never map an API error
to `pass`. Never log the key. Never send secrets in the state; the gate is given
the sanitized report, not raw config or logs.

## Fallback matrix

| Situation | Behaviour |
| --- | --- |
| `TYPESAFE_API_KEY` unset | print `JEV_UNAVAILABLE`; Gate Jev is non-passing and non-blocking |
| API/network error | print `JEV_UNAVAILABLE` + reason; non-passing |
| Valid response below thresholds | fail; report the three answers |
| `--require-jev` passed | `JEV_UNAVAILABLE` is a hard failure |

Gate 1 + Gate 2 are sufficient to ship when Jev is unavailable. Never claim
Jev approved a change it never saw.

## Do not install jev-gateway here

`jev-gateway` 0.6.0 targets stable OpenCode **v1.18.x** and states: "OpenCode v2
is out of scope: no `previous_response_id` chaining, namespaces, or
`additional_tools` behavior is assumed." This host runs OpenCode V2 (currently v2.5.1; see `scripts/health-check.sh` for the pinned version). The gateway also
disables V2 `CODE_MODE`/`NATIVE_LLM` and pins one upstream. Do not install it
unless upstream ships a reviewed V2 plugin.

## Usable now

The MIT `typesafe-ai` agent skill (`~/.config/opencode/skills/typesafe-ai`) is
installed for writing correct Jev code. It needs no key and changes no runtime.
