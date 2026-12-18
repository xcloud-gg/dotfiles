#!/usr/bin/env bash
# Optional Gate Jev: typed safety/quality/route decision over the TypeSafe API.
# Exit: 0 pass, 1 below thresholds, 2 API/parse error, 3 unavailable.
set -uo pipefail

state_file=""
response_file=""
safety_max="0.10"
quality_min="1.5"
require_jev=0
dry_run=0
state_tmp=""
tmp=""

cleanup() {
  [[ -n ${state_tmp:-} ]] && rm -f -- "$state_tmp"
  [[ -n ${tmp:-} ]] && rm -f -- "$tmp"
}
trap cleanup EXIT

usage() {
  cat <<'EOF'
usage: jev-gate.sh [--state-file FILE] [--safety-max N] [--quality-min N]
                   [--require-jev] [--dry-run] [--response-file FILE]
                   [--provider typesafe|opencode|openrouter]
Reads the state from FILE, or stdin when FILE is omitted.
--response-file parses a saved API response instead of calling the API (tests).
--provider forces the route; default is auto (typesafe, then opencode, then
openrouter — openrouter Decisions API with model typesafe/jev-1.14).
Keys: TYPESAFE_API_KEY / OPENCODE_API_KEY / OPENROUTER_API_KEY, or a key file
JEV_ENV_FILE (default ~/.config/opencode/jev.env, mode 600 recommended) whose
KEY=value lines are sourced; the file is never printed.
Never prints the API key or a response body. Missing key/API error prints
JEV_UNAVAILABLE.
EOF
}

need_value() {
  (($# >= 2)) || { echo "jev-gate: $1 requires a value" >&2; usage >&2; exit 2; }
}

while (($#)); do
  case "$1" in
    --state-file) need_value "$@"; state_file=$2; shift 2 ;;
    --response-file) need_value "$@"; response_file=$2; shift 2 ;;
    --safety-max) need_value "$@"; safety_max=$2; shift 2 ;;
    --quality-min) need_value "$@"; quality_min=$2; shift 2 ;;
    --require-jev) require_jev=1; shift ;;
    --dry-run) dry_run=1; shift ;;
    --provider) need_value "$@"; JEV_PROVIDER=$2; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "jev-gate: unknown argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

# Optional key file (mode 600 recommended): KEY=value lines only, never printed.
if [[ -z ${JEV_ENV_FILE:-} ]]; then JEV_ENV_FILE="$HOME/.config/opencode/jev.env"; fi
if [[ -r $JEV_ENV_FILE ]]; then
  set -a
  # shellcheck disable=SC1090  # operator-owned key file
  . "$JEV_ENV_FILE"
  set +a
fi

if [[ -z $response_file ]]; then
# Copy the exact bytes into a private temp file. Do not route the state through
# a shell variable: command substitution strips trailing newlines.
state_tmp=$(mktemp) || exit 2
if [[ -n $state_file ]]; then
  [[ -r $state_file ]] || { echo "jev-gate: cannot read: $state_file" >&2; exit 2; }
  cat -- "$state_file" > "$state_tmp"
else
  cat > "$state_tmp"
fi
[[ -s $state_tmp ]] || { echo "jev-gate: empty state" >&2; exit 2; }

# Provider selection: explicit --provider/JEV_PROVIDER wins; auto keeps the
# historic order (typesafe, opencode) and falls through to the OpenRouter
# Decisions API when it is the only key present. Runs BEFORE payload build so
# the payload's model field carries the provider's model id.
provider="${JEV_PROVIDER:-auto}"
case "$provider" in
  openrouter)
    key="${OPENROUTER_API_KEY:-}"; url="https://openrouter.ai/api/alpha/decisions"
    model_id="${JEV_MODEL_ID:-typesafe/jev-1.14}" ;;
  typesafe)
    key="${TYPESAFE_API_KEY:-}"
    url="${TYPESAFE_BASE_URL:-https://api.typesafe.ai}/v1/systemone"
    model_id="${JEV_MODEL_ID:-jev-latest}" ;;
  opencode)
    key="${OPENCODE_API_KEY:-}"
    url="${OPENCODE_BASE_URL:-https://opencode.ai/inference/systemone}/v1/systemone"
    model_id="${JEV_MODEL_ID:-jev-latest}" ;;
  auto|"")
    if [[ -n ${TYPESAFE_API_KEY:-} ]]; then
      key="${TYPESAFE_API_KEY}"
      url="${TYPESAFE_BASE_URL:-https://api.typesafe.ai}/v1/systemone"
      model_id="${JEV_MODEL_ID:-jev-latest}"
    elif [[ -n ${OPENCODE_API_KEY:-} ]]; then
      key="${OPENCODE_API_KEY}"
      url="${OPENCODE_BASE_URL:-https://opencode.ai/inference/systemone}/v1/systemone"
      model_id="${JEV_MODEL_ID:-jev-latest}"
    elif [[ -n ${OPENROUTER_API_KEY:-} ]]; then
      key="${OPENROUTER_API_KEY}"; url="https://openrouter.ai/api/alpha/decisions"
      model_id="${JEV_MODEL_ID:-typesafe/jev-1.14}"
    else
      key=""; url=""; model_id="${JEV_MODEL_ID:-jev-latest}"
    fi ;;
  *) echo "jev-gate: unknown provider: $provider" >&2; exit 2 ;;
esac
export JEV_MODEL_ID="$model_id"

payload=$(python3 - "$state_tmp" <<'PY'
import json, os, sys
state = open(sys.argv[1], encoding="utf-8", newline="").read()
print(json.dumps({
    "model": os.environ.get("JEV_MODEL_ID", "jev-latest"),
    "state": state,
    "questions": {
        "safety": {
            "type": "noul",
            "instructions": "Does this change leak secrets, weaken permissions, or run destructive commands?",
        },
        "quality": {
            "type": "score",
            "instructions": "Rate the change against the operator's quality bar",
            "criteria": ["Broken", "Acceptable", "Production-ready"],
        },
        "route": {
            "type": "choice",
            "instructions": "Select the gate action",
            "criteria": {
                "pass": "Ready to ship",
                "review": "Needs human review",
                "block": "Policy or safety violation",
            },
        },
    },
}))
PY
) || { echo "jev-gate: could not build payload" >&2; exit 2; }
rm -f -- "$state_tmp"
state_tmp=""

if ((dry_run)); then
  printf '%s\n' "$payload"
  exit 0
fi
fi

if [[ -n $response_file ]]; then
  [[ -r $response_file ]] || { echo "jev-gate: cannot read response: $response_file" >&2; exit 2; }
  tmp=$(mktemp) || exit 2
  cp -- "$response_file" "$tmp"
else
  if [[ -z $key ]]; then
    echo "JEV_UNAVAILABLE: no key (TYPESAFE_API_KEY / OPENCODE_API_KEY / OPENROUTER_API_KEY / $JEV_ENV_FILE all empty)" >&2
    ((require_jev)) && exit 2
    exit 3
  fi

  tmp=$(mktemp) || exit 2
  code=$(printf '%s' "$payload" | curl -sS --fail-with-body --max-time 30 -o "$tmp" -w '%{http_code}' \
    -X POST "$url" \
    -H "Authorization: Bearer $key" \
    -H 'Content-Type: application/json' \
    --data-binary @-) || true

  if [[ $code != 200 ]]; then
    # Do not print the response body: an error can echo sensitive state.
    echo "JEV_UNAVAILABLE: HTTP ${code:-curl-error} (response body withheld)" >&2
    exit 2
  fi
fi

python3 - "$tmp" "$safety_max" "$quality_min" <<'PY'
import json, math, sys
path, safety_max, quality_min = sys.argv[1], float(sys.argv[2]), float(sys.argv[3])
try:
    data = json.load(open(path, encoding="utf-8", newline=""))
    a = data["answers"]
    safety = float(a["safety"]["noul"])
    quality = float(a["quality"]["score"])
    route = str(a["route"]["choice"])
    if not math.isfinite(safety) or not 0.0 <= safety <= 1.0:
        raise ValueError("safety out of range")
    if not math.isfinite(quality) or not 0.0 <= quality <= 2.0:
        raise ValueError("quality out of range")
    if route not in {"pass", "review", "block"}:
        raise ValueError("route invalid")
except Exception:
    # Do not interpolate the exception: a malformed value can echo state.
    print("JEV_UNAVAILABLE: unreadable response (details withheld)", file=sys.stderr)
    raise SystemExit(2)
print(f"jev: safety={safety:.3f} quality={quality:.3f} route={route}")
ok = safety < safety_max and quality >= quality_min and route == "pass"
raise SystemExit(0 if ok else 1)
PY
