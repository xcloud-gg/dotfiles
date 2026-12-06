#!/usr/bin/env bash
# Smoke-test every active chat model pin with one real request each, then
# record the results in tests/models-smoke.txt. Run it on demand, since each
# run sends a few real requests:
#   tests/models-smoke.sh
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
out=tests/models-smoke.txt

oc_bin=${OPENCODE_BIN:-$(command -v opencode 2>/dev/null || true)}
if [[ -z $oc_bin && -x $HOME/.opencode/bin/opencode ]]; then oc_bin=$HOME/.opencode/bin/opencode; fi
if [[ -z $oc_bin ]]; then
  echo "tests/models-smoke.sh: opencode binary not found; set OPENCODE_BIN" >&2
  exit 2
fi

# The same pin list tests/verify.sh checks. An image pin is left out: it is
# not a chat model and has its own evidence file.
image_pins=$(grep -oE '"image_generate": \{ "model": "[^"]+"' dot_config/opencode/opencode.jsonc \
  | sed -E 's/.*"model": "(.*)"/\1/')
pins=$({ grep -hE '^model:' dot_config/opencode/agents/*.md | sed 's/^model: //'
  grep -oE '"model": "[^"]+"' dot_config/opencode/opencode.jsonc | sed -E 's/"model": "(.*)"/\1/'; } \
  | grep -vxF "$image_pins" | sort -u)

work=$(mktemp -d /tmp/opencode/model-smoke.XXXXXX)
trap 'rm -rf "$work"' EXIT

fail=0
{
  echo "# One line per active chat model pin: <provider/model#variant> <exit code> <date>."
  echo "# Written by tests/models-smoke.sh from one real request per pin."
  while IFS= read -r id; do
    # stdin is closed for the request so it cannot swallow the remaining pins
    (cd "$work" && timeout 120 "$oc_bin" run --archived --title "model smoke" -m "$id" \
      "Reply with exactly the word OK and nothing else. Do not call any tools." </dev/null >/dev/null 2>&1)
    rc=$?
    echo "$id $rc $(date +%F)"
    [[ $rc -eq 0 ]] || fail=1
  done <<<"$pins"
} > "$out"

echo "tests/models-smoke.sh: wrote $out with $(grep -vc '^#' "$out") pins; failing=$fail"
exit "$fail"
