#!/usr/bin/env bash
# Deterministic permission round-trip in an isolated temporary HOME.
# Confirms restore-perms.sh -> 0775/0664 and harden-perms.sh -> 0700/0600.
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=perms-manifest.sh
source "$script_dir/perms-manifest.sh"

tmp=$(mktemp -d)
cleanup() {
  find "$tmp" -mindepth 1 -delete 2>/dev/null || true
  rmdir "$tmp" 2>/dev/null || true
}
trap cleanup EXIT

for d in "${PERM_DIRS[@]}"; do
  mkdir -p "$tmp/${d#"$HOME"/}"
done
for f in "${PERM_FILES[@]}"; do
  rel=${f#"$HOME"/}
  mkdir -p "$tmp/$(dirname "$rel")"
  : > "$tmp/$rel"
  chmod 664 "$tmp/$rel"
done

mode_is() {
  local want=$1 p=$2 got
  got=$(stat -c '%a' "$p" 2>/dev/null || echo '?')
  [[ $got == "$want" ]] || { echo "perms-roundtrip: $p is $got, expected $want" >&2; exit 1; }
}

HOME=$tmp "$script_dir/restore-perms.sh" >/dev/null
for d in "${PERM_DIRS[@]}"; do mode_is 775 "$tmp/${d#"$HOME"/}"; done
for f in "${PERM_FILES[@]}"; do mode_is 664 "$tmp/${f#"$HOME"/}"; done

HOME=$tmp "$script_dir/harden-perms.sh" >/dev/null
for d in "${PERM_DIRS[@]}"; do mode_is 700 "$tmp/${d#"$HOME"/}"; done
for f in "${PERM_FILES[@]}"; do mode_is 600 "$tmp/${f#"$HOME"/}"; done

echo "perms-roundtrip: PASS"
