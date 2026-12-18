#!/usr/bin/env bash
# CLI smoke: add/update/status, parallel adds, malformed and oversized manifests,
# and control-character rejection. Uses a temporary worktree.
set -euo pipefail

dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
S=""
for cand in "$dir/progress.sh" "$dir/executable_progress.sh"; do
  if [[ -f $cand ]]; then S=$cand; break; fi
done
[[ -n $S ]] || { echo "test-progress: progress.sh missing or not executable" >&2; exit 1; }
root=$(mktemp -d)
cleanup() {
  find "$root" -mindepth 1 -delete 2>/dev/null || true
  rmdir "$root" 2>/dev/null || true
}
trap cleanup EXIT
mkdir -p "$root/.opencode"
F="$root/.opencode/progress.json"

bash "$S" --file "$F" add --id t1 --title "Task one" --total 10
bash "$S" --file "$F" update --id t1 --done 4
out=$(bash "$S" --file "$F" status)
[[ $out == *"40%"* ]] || { echo "test-progress: status missing 40%" >&2; exit 1; }
[[ $out != *"Progress —"* ]] || { echo "test-progress: option-first status rendered the board" >&2; exit 1; }
[[ $(wc -l <<<"$out") -eq 1 ]] || { echo "test-progress: status was not one line" >&2; exit 1; }

render=$(bash "$S" --file "$F" render)
[[ $render == *"elapsed"* && $render == *"ETA"* ]] || { echo "test-progress: render missing elapsed/ETA labels" >&2; exit 1; }

bash "$S" --file "$F" render --width 20 > "$root/.opencode/w20.txt"
python3 - "$root/.opencode/w20.txt" <<'PY'
import sys
lines = open(sys.argv[1]).read().splitlines()
if any(len(line) > 20 for line in lines):
    raise SystemExit("width 20 line exceeded 20 columns")
PY
bash "$S" --file "$F" render --width 1 > "$root/.opencode/w1.txt"
python3 - "$root/.opencode/w1.txt" <<'PY'
import sys
lines = open(sys.argv[1]).read().splitlines()
if any(len(line) > 1 for line in lines):
    raise SystemExit("width 1 line exceeded 1 column")
PY

if bash "$S" --file "$F" add --id $'abc\n' --title "Bad id" >/dev/null 2>&1; then
  echo "test-progress: trailing-newline id accepted" >&2
  exit 1
fi

(cd "$root" && bash "$S" --file progress.json add --id rel --title "Relative" --total 1 >/dev/null)
[[ -f "$root/progress.json" ]] || { echo "test-progress: relative --file failed" >&2; exit 1; }

boolfile="$root/.opencode/bool.json"
printf '{"version":true,"tasks":[]}' > "$boolfile"
if bash "$S" --file "$boolfile" add --id x --title "Bool" >/dev/null 2>&1; then
  echo "test-progress: boolean version accepted" >&2
  exit 1
fi

(
  bash "$S" --file "$F" add --id a --title "Task A" >/dev/null &
  bash "$S" --file "$F" add --id b --title "Task B" >/dev/null &
  wait
)
python3 - "$F" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
ids = {task["id"] for task in data["tasks"]}
missing = {"t1", "a", "b"} - ids
if missing:
    raise SystemExit(f"missing tasks after parallel add: {sorted(missing)}")
PY

bash "$S" --file "$F" update --id t1 --eta 30
bash "$S" --file "$F" update --id t1 --status finished
if bash "$S" --file "$F" update --id t1 --status working >/dev/null 2>&1; then
  echo "test-progress: terminal task was resurrected by update" >&2
  exit 1
fi
terminal=$(bash "$S" --file "$F" render --width 200)
[[ $terminal == *"-- ETA finished"* ]] || { echo "test-progress: finished row missing -- ETA" >&2; exit 1; }
[[ $terminal != *"30s ETA finished"* ]] || { echo "test-progress: finished row leaked stale ETA" >&2; exit 1; }
bash "$S" --file "$F" reopen --id t1
bash "$S" --file "$F" update --id t1 --eta 30
bash "$S" --file "$F" update --id t1 --status failed
terminal=$(bash "$S" --file "$F" render --width 200)
[[ $terminal == *"-- ETA failed"* ]] || { echo "test-progress: failed row missing -- ETA" >&2; exit 1; }
[[ $terminal != *"30s ETA failed"* ]] || { echo "test-progress: failed row leaked stale ETA" >&2; exit 1; }

bad="$root/.opencode/bad.json"
printf '{' > "$bad"
if bash "$S" --file "$bad" status >/dev/null 2>&1; then
  echo "test-progress: malformed manifest accepted" >&2
  exit 1
fi

big="$root/.opencode/big.json"
python3 -c 'import sys; sys.stdout.write(" " * (256 * 1024 + 1))' > "$big"
if bash "$S" --file "$big" status >/dev/null 2>&1; then
  echo "test-progress: oversized manifest accepted" >&2
  exit 1
fi

near="$root/.opencode/near.json"
python3 - "$near" <<'PY'
import json, sys
tasks = []
for i in range(2000):
    tasks.append({"id": f"t{i}", "title": "x" * 120, "status": "working", "total": 0, "done": 0})
    text = json.dumps({"version": 1, "tasks": tasks})
    if len(text.encode()) >= 250000:
        break
open(sys.argv[1], "w").write(text)
PY
before=$(sha256sum "$near")
if bash "$S" --file "$near" add --id overflow --title "Overflow" >/dev/null 2>&1; then
  echo "test-progress: oversized output accepted" >&2
  exit 1
fi
[[ $(sha256sum "$near") == "$before" ]] || { echo "test-progress: failed write changed the manifest" >&2; exit 1; }

if bash "$S" --file "$F" add --id bad --title $'bad\033[31m' >/dev/null 2>&1; then
  echo "test-progress: control-character title accepted" >&2
  exit 1
fi

echo "test-progress: PASS"
