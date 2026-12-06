#!/usr/bin/env bash
# Roll back the one-way permission hardening to the modes recorded before it:
# directories 0775, files 0664, tool-output files 0664. This intentionally
# loosens permissions; use it only as part of a rollback.
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=perms-manifest.sh
source "$script_dir/perms-manifest.sh"

for d in "${PERM_DIRS[@]}"; do
  [[ -L $d ]] && continue
  [[ -d $d ]] && chmod 775 -- "$d"
done

for f in "${PERM_FILES[@]}"; do
  [[ -L $f ]] && continue
  [[ -f $f ]] && chmod 664 -- "$f"
done

tool="$HOME/.local/share/opencode/tool-output"
if [[ -d $tool && ! -L $tool ]]; then
  find "$tool" -maxdepth 1 -type f -exec chmod 664 -- {} +
fi

echo "restore-perms: pre-change modes restored (dirs 0775, files 0664)"
