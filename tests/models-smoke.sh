#!/usr/bin/env bash
# Smoke-test every active chat model route with one real request each, then
# record the results in tests/models-smoke.txt. Run it on demand, since each
# run sends a few real requests:
#   tests/models-smoke.sh
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
out=tests/models-smoke.txt
table=dot_config/opencode/skills/advisor/references/routing-table.md

oc_bin=${OPENCODE_BIN:-$(command -v opencode 2>/dev/null || true)}
if [[ -z $oc_bin && -x $HOME/.opencode/bin/opencode ]]; then oc_bin=$HOME/.opencode/bin/opencode; fi
if [[ -z $oc_bin ]]; then
  echo "tests/models-smoke.sh: opencode binary not found; set OPENCODE_BIN" >&2
  exit 2
fi

# The same routes tests/verify.sh checks: the agent and config pins and the
# routing table's active routes. An image pin is left out, because it is not a
# chat model and has its own evidence file.
image_pins=$(grep -oE '"image_generate": \{ "model": "[^"]+"' dot_config/opencode/opencode.jsonc \
  | sed -E 's/.*"model": "(.*)"/\1/')
routes=$({
  grep -hE '^model:' dot_config/opencode/agents/*.md | sed 's/^model: //'
  grep -oE '"model": "[^"]+"' dot_config/opencode/opencode.jsonc | sed -E 's/"model": "(.*)"/\1/'
  sed -n '/^## Active routes/,/^## Preferred routes/p' "$table" \
    | grep -E '^\|' | grep -oE '`[a-z-]+/[A-Za-z0-9._:-]+(#[a-z]+)?`' | tr -d '`'
} | grep -vxF "$image_pins" | sort -u)

work=$(mktemp -d /tmp/opencode/model-smoke.XXXXXX)
trap 'rm -rf "$work"' EXIT

# A route passes only when the request exits 0 and the reply ends with the
# word OK, so an empty or wrong answer is not recorded as a pass.
fail=0
{
  echo "# One line per active chat model route: <provider/model#variant> <exit code> <date> <OK or FAILED>."
  echo "# Written by tests/models-smoke.sh from one real request per route."
  while IFS= read -r id; do
    # stdin is closed for the request so it cannot swallow the remaining routes
    (cd "$work" && timeout 120 "$oc_bin" run --archived --title "model smoke" -m "$id" \
      "Reply with exactly the word OK and nothing else. Do not call any tools." </dev/null >"$work/out" 2>/dev/null)
    rc=$?
    last=$(sed -E $'s/\x1B\\[[0-9;]*[mK]//g' "$work/out" | grep -v '^[[:space:]]*$' | tail -1)
    if [[ $rc -eq 0 && $last =~ (^|[^A-Za-z])OK$ ]]; then
      echo "$id $rc $(date +%F) OK"
    else
      echo "$id $rc $(date +%F) FAILED"
      fail=1
    fi
  done <<<"$routes"
} > "$out"

echo "tests/models-smoke.sh: wrote $out with $(grep -vc '^#' "$out") routes; failing=$fail"
exit "$fail"
