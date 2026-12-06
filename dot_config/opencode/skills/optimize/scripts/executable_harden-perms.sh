#!/usr/bin/env bash
# Harden only the explicit allowlist. Idempotent, non-recursive.
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=perms-manifest.sh
source "$script_dir/perms-manifest.sh"

dirs=("${PERM_DIRS[@]}")
files=("${PERM_FILES[@]}")

changed=0
for d in "${dirs[@]}"; do
  [[ -L $d ]] && { printf 'skip symlink %s\n' "$d"; continue; }
  [[ -d $d ]] || continue
  before=$(stat -c '%a' "$d")
  if [[ $before != 700 ]]; then chmod 700 -- "$d"; changed=$((changed + 1)); fi
  printf '%s %s\n' "$(stat -c '%a' "$d")" "$d"
done

for f in "${files[@]}"; do
  [[ -L $f ]] && { printf 'skip symlink %s\n' "$f"; continue; }
  [[ -f $f ]] || continue
  before=$(stat -c '%a' "$f")
  if [[ $before != 600 ]]; then chmod 600 -- "$f"; changed=$((changed + 1)); fi
  printf '%s %s\n' "$(stat -c '%a' "$f")" "$f"
done

tool="$HOME/.local/share/opencode/tool-output"
if [[ -d $tool && ! -L $tool ]]; then
  while IFS= read -r -d '' f; do
    before=$(stat -c '%a' "$f")
    if [[ $before != 600 ]]; then chmod 600 -- "$f"; changed=$((changed + 1)); fi
    printf '%s %s\n' "$(stat -c '%a' "$f")" "$f"
  done < <(find "$tool" -maxdepth 1 -type f -print0)
fi

printf 'harden-perms: %d mode change(s)\n' "$changed"
