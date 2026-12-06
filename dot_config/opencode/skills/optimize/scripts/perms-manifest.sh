# Shared permission inventory for harden-perms.sh and health-check.sh.
# Sourced, not executed.
#
# PERM_FILES is the hardener's output order (the original interleaved order).
# Stable files are never rewritten by the services and require 0600.
# Volatile files are rewritten by Herdr/OpenCode; a 0700 parent is the durable
# access boundary, and the checker accepts either 0600 or a 0700 parent.

PERM_DIRS=(
  "$HOME/.config/herdr"
  "$HOME/.local/state/herdr"
  "$HOME/.local/state/herdr/agent-detection"
  "$HOME/.local/state/herdr/agent-detection/remote"
  "$HOME/.local/state/opencode"
  "$HOME/.local/share/opencode"
  "$HOME/.local/share/opencode/log"
  "$HOME/.local/share/opencode/tool-output"
)

PERM_STABLE_FILES=(
  "$HOME/.config/herdr/config.toml"
  "$HOME/.local/state/opencode/prompt-history.jsonl"
  "$HOME/.local/state/opencode/frecency.jsonl"
  "$HOME/.local/state/opencode/model.json"
  "$HOME/.local/share/opencode/memory.jsonl"
  "$HOME/.local/share/opencode/log/opencode.log"
)

PERM_VOLATILE_FILES=(
  "$HOME/.local/state/herdr/agent-detection/status.toml"
  "$HOME/.local/state/opencode/session.json"
)

PERM_FILES=(
  "$HOME/.config/herdr/config.toml"
  "$HOME/.local/state/herdr/agent-detection/status.toml"
  "$HOME/.local/state/opencode/prompt-history.jsonl"
  "$HOME/.local/state/opencode/frecency.jsonl"
  "$HOME/.local/state/opencode/model.json"
  "$HOME/.local/state/opencode/session.json"
  "$HOME/.local/share/opencode/memory.jsonl"
  "$HOME/.local/share/opencode/log/opencode.log"
)
