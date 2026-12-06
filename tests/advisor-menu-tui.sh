#!/usr/bin/env bash
# Drive a real OpenCode TUI in tmux and check the Advisor palette menu:
#   tests/advisor-menu-tui.sh
# It starts its own TUI in a scratch folder and checks the menu on the home
# screen and inside an open session. Opening that session sends one request to
# the default model, so it needs tmux, an opencode binary and a working default
# model. It removes its scratch folder and TUI when it ends.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1

oc_bin=${OPENCODE_BIN:-$(command -v opencode 2>/dev/null || true)}
if [[ -z $oc_bin && -x $HOME/.opencode/bin/opencode ]]; then oc_bin=$HOME/.opencode/bin/opencode; fi
if ! command -v tmux >/dev/null 2>&1; then
  echo "tests/advisor-menu-tui.sh: tmux not found" >&2
  exit 2
fi
if [[ -z $oc_bin ]]; then
  echo "tests/advisor-menu-tui.sh: opencode binary not found; set OPENCODE_BIN" >&2
  exit 2
fi

session=oc-advisor-menu-test
work=$(mktemp -d /tmp/opencode/advisor-menu.XXXXXX)
cleanup() { tmux kill-session -t "$session" 2>/dev/null; rm -rf "$work"; }
trap cleanup EXIT
fail=0
ok() { printf 'ok   %s\n' "$*"; }
bad() { printf 'FAIL %s\n' "$*" >&2; fail=1; }
screen() { tmux capture-pane -p -t "$session"; }
send() { tmux send-keys -t "$session" "$@"; }

# Palette order, first entry first.
commands=(/advisor/stuck /advisor/panel /advisor/done /advisor/plan /advisor/blind)

tmux kill-session -t "$session" 2>/dev/null
tmux new-session -d -s "$session" -x 220 -y 60 -c "$work" "$oc_bin"
started=""
for _ in $(seq 1 40); do
  if screen | grep -q 'Ask anything'; then started=1; break; fi
  sleep 1
done
if [[ -z $started ]]; then
  bad "the TUI did not reach its prompt"
  exit 1
fi

# An entry must only show its command. It must not put text in the prompt,
# change text that is already typed, or start anything.
choose() {  # WHERE ENTRY_INDEX EXPECTED_COMMAND [TEXT_ALREADY_TYPED]
  if [[ -n ${4:-} ]]; then send "$4"; sleep 1; fi
  send C-p; sleep 2
  if ! screen | grep -q 'Search commands'; then
    bad "$1: the palette did not open for entry $2"
    return
  fi
  send C-u "Advisor"; sleep 2
  local shown
  shown=$(screen | grep -c 'Advisor: ')
  if [[ $shown -ne 5 ]]; then bad "$1: the palette shows $shown Advisor entries, expected 5"; fi
  local i
  for i in $(seq 1 "$2"); do send Down; done
  send Enter; sleep 2
  local label="$1 entry $2"
  if screen | grep -qF -- "$3"; then
    ok "$label shows $3"
  else
    bad "$label did not show $3"
  fi
  if screen | grep -qE '^[[:space:]]*┃[[:space:]]*/advisor/'; then
    bad "$label put text into the prompt"
  fi
  if [[ -n ${4:-} ]] && ! screen | grep -qF -- "$4"; then
    bad "$label changed the text that was already typed"
  fi
  if screen | grep -q -E 'Run the .advisor. workflow|Load the .advisor. skill'; then
    bad "$label started an advisor"
  fi
  send Escape; sleep 1
  if screen | grep -qF -- "$3"; then bad "$label dialog stayed open after Escape"; fi
  # Ctrl+C clears a prompt that has text but exits the TUI when it is empty.
  if [[ -n ${4:-} ]]; then send C-c; sleep 1; fi
}

for i in 0 1 2 3 4; do
  choose "home" "$i" "${commands[$i]}"
done
choose "home" 3 "/advisor/plan" "focus-note"

# Ctrl+P must stay closed over a dialog that has a text field.
dialog() {  # WHERE LEADER_KEY DIALOG_TITLE_PATTERN LABEL
  send C-x; sleep 1
  send "$2"; sleep 2
  if ! screen | grep -q -- "$3"; then
    bad "$1: could not open the $4"
    send Escape; sleep 1
    return
  fi
  send C-p; sleep 2
  if screen | grep -q 'Search commands'; then
    bad "$1: the palette opened over the $4"
  else
    ok "$1: the palette stays closed over the $4"
  fi
  send Escape; sleep 1
}
dialog "home" m 'Search models' 'model list'
dialog "home" l 'sessions in' 'session list'

# One real request opens a session in the scratch folder.
send "Reply with exactly the single word PONG-NESTED. Do not call any tools."
send Enter
opened=""
for _ in $(seq 1 90); do
  # The request itself shows once while it is typed and sent; a second line is
  # the reply.
  if [[ $(screen | grep -c 'PONG-NESTED') -ge 2 ]]; then opened=1; break; fi
  sleep 1
done
if [[ -z $opened ]]; then
  bad "the session did not answer, so the menu was not checked inside a session"
  exit 1
fi
ok "a session is open for the in-session checks"

for i in 0 1 2 3 4; do
  choose "session" "$i" "${commands[$i]}"
done
choose "session" 3 "/advisor/plan" "session-note"
# Inside a session, rename (Ctrl+R) is a dialog with a text field.
send C-r; sleep 2
if screen | grep -q 'Rename session'; then
  send C-p; sleep 2
  if screen | grep -q 'Search commands'; then
    bad "session: the palette opened over the rename dialog"
  else
    ok "session: the palette stays closed over the rename dialog"
  fi
  send Escape; sleep 1
else
  bad "session: could not open the rename dialog"
fi

exit "$fail"
