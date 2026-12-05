#!/bin/sh
# First apply: pin the green palette when applying to the real home and a DMS
# session is running. Staged applies (e.g. --destination /tmp/x) skip this, and
# headless installs run `xcloud-dots theme green` after login.
set -eu

[ "${PWD:-}" = "${HOME:-/nonexistent}" ] || exit 0
[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || exit 0
command -v dms >/dev/null 2>&1 || exit 0
[ -x "$HOME/.local/bin/xcloud-dots" ] || exit 0

"$HOME/.local/bin/xcloud-dots" theme green
