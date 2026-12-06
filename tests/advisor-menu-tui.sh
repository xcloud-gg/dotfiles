#!/usr/bin/env bash
# Drive a real OpenCode TUI in tmux and check the Advisor palette menu:
#   tests/advisor-menu-tui.sh
# It starts its own TUI in a scratch folder, sends no prompt and leaves nothing
# behind. It needs tmux and an opencode binary. It covers the home screen; the
# same steps inside an open session were checked by hand when the menu was built.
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

# Ctrl+C clears a prompt that has text, but exits the TUI when the prompt is
# empty, so it is sent only after a choice left text behind.
dirty=0
clear_prompt() {
  if [[ $dirty -eq 1 ]]; then send C-c; sleep 1; dirty=0; fi
}

choose() {  # ENTRY_INDEX EXPECTED_START [TEXT_ALREADY_TYPED]
  clear_prompt
  if [[ -n ${3:-} ]]; then send "$3"; sleep 1; fi
  send C-p; sleep 2
  if ! screen | grep -q 'Search commands'; then
    bad "the palette did not open for entry $1"
    return
  fi
  send C-u "Advisor"; sleep 2
  local shown
  shown=$(screen | grep -c 'Advisor: ')
  if [[ $shown -ne 5 ]]; then bad "the palette shows $shown Advisor entries, expected 5"; fi
  local i
  for i in $(seq 1 "$1"); do send Down; done
  send Enter; sleep 3
  local got
  got=$(screen | grep -E '/advisor/' | grep -v 'Add your focus' \
    | sed -E 's/^[[:space:]]*[^[:space:]]+[[:space:]]+//' | cut -c1-60)
  if [[ $got == "$2"* ]]; then
    ok "entry $1 leaves '$got' in the prompt"
  else
    bad "entry $1 left '${got:-nothing}', expected text starting with $2"
  fi
  if screen | grep -q -E 'Run the .advisor. workflow|Load the .advisor. skill'; then
    bad "entry $1 submitted a prompt"
  fi
  dirty=1
}

for i in 0 1 2 3 4; do
  choose "$i" "${commands[$i]}"
done
if [[ $fail -eq 0 ]]; then ok "choosing an entry sends nothing"; fi

# Text already typed must follow the command, since a command runs only at the
# start of the prompt.
choose 3 "/advisor/plan focus-note" "focus-note"

# Ctrl+P must not open the palette over a dialog that has a text field, so an
# Advisor entry cannot be chosen while another field has focus.
dialog() {  # LEADER_KEY DIALOG_TITLE_PATTERN LABEL
  clear_prompt
  send C-x; sleep 1
  send "$1"; sleep 2
  if ! screen | grep -q -- "$2"; then
    bad "could not open the $3 for the palette check"
    send Escape; sleep 1
    return
  fi
  send C-p; sleep 2
  if screen | grep -q 'Search commands'; then
    bad "the palette opened over the $3"
  else
    ok "the palette stays closed over the $3"
  fi
  send Escape; sleep 1
}
dialog m 'Search models' 'model list'
dialog l 'sessions in' 'session list'

exit "$fail"
