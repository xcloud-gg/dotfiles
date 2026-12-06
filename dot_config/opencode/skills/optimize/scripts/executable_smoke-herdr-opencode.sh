#!/usr/bin/env bash
# Headless Herdr + OpenCode smoke test in an isolated named session.
# Verifies that the official OpenCode integration reports agent identity and
# full lifecycle authority, then removes the session and test data.
set -euo pipefail

name="optimize-smoke-$$"
proj="/tmp/opencode/$name"
log="/tmp/opencode/$name-server.log"
ws=""
pane=""
ses=""

cleanup() {
  set +e
  [[ -n $ws ]] && HERDR_SESSION=$name herdr workspace close "$ws" >/dev/null 2>&1
  HERDR_SESSION=$name herdr session stop "$name" >/dev/null 2>&1
  HERDR_SESSION=$name herdr session delete "$name" >/dev/null 2>&1
  if [[ -n $ses && -d $proj ]]; then
    (cd "$proj" && opencode session delete "$ses" >/dev/null 2>&1)
  fi
  rmdir "$proj" >/dev/null 2>&1
}
trap cleanup EXIT

command -v herdr >/dev/null || { echo "smoke: herdr missing" >&2; exit 1; }
command -v opencode >/dev/null || { echo "smoke: opencode missing" >&2; exit 1; }

install -d -m700 "$proj"
HERDR_SESSION=$name herdr server >"$log" 2>&1 &
for _ in $(seq 1 50); do
  HERDR_SESSION=$name herdr status 2>/dev/null | grep -q 'status: running' && break
  sleep 0.2
done
HERDR_SESSION=$name herdr status 2>/dev/null | grep -q 'status: running' \
  || { echo "smoke: herdr server did not start" >&2; exit 1; }

created=$(HERDR_SESSION=$name herdr workspace create --cwd "$proj" --label "$name" --no-focus)
pane=$(python3 -c 'import json,sys; print(json.load(sys.stdin)["result"]["root_pane"]["pane_id"])' <<<"$created")
ws=$(python3 -c 'import json,sys; print(json.load(sys.stdin)["result"]["workspace"]["workspace_id"])' <<<"$created")

ses=$(cd "$proj" && opencode api post /api/session \
  -d "{\"title\":\"$name\",\"location\":{\"directory\":\"$proj\"}}" \
  | python3 -c 'import json,sys; print(json.load(sys.stdin)["data"]["id"])')
[[ $ses == ses* ]] || { echo "smoke: session create failed" >&2; exit 1; }

started=$(HERDR_SESSION=$name herdr agent start "$name" --kind opencode --pane "$pane" \
  --timeout 60000 -- --session "$ses")
python3 - "$started" <<'PY'
import json, sys
d = json.loads(sys.argv[1])["result"]["agent"]
assert d.get("agent_session", {}).get("source") == "herdr:opencode", d
assert d.get("screen_detection_skipped") is True, d
print("smoke: source=herdr:opencode screen_detection_skipped=true")
PY

echo "smoke: PASS"
