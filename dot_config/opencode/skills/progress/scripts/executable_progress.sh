#!/usr/bin/env bash
# Task progress manifest CLI: add/update/reopen/clear (locked, atomic) and
# status/render (read-only). The manifest is <worktree>/.opencode/progress.json.
set -euo pipefail

dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cmd=""
skip=0
for arg in "$@"; do
  if ((skip)); then skip=0; continue; fi
  if [[ $arg == --file ]]; then skip=1; continue; fi
  cmd=$arg
  break
done

if [[ -z $cmd ]]; then
  cat >&2 <<'EOF'
usage: progress.sh [--file FILE] add --id ID --title TEXT [--total N] [--status S] [--eta S] [--session SES]
       progress.sh [--file FILE] update --id ID [--done N] [--total N] [--status S] [--eta S]
       progress.sh [--file FILE] reopen --id ID
       progress.sh [--file FILE] clear
       progress.sh [--file FILE] status
       progress.sh [--file FILE] render [--width N]
EOF
  exit 2
fi

case "$cmd" in
  status|render) exec node "$dir/progress-status.mjs" "$@" ;;
  *) exec python3 "$dir/progress.py" "$@" ;;
esac
