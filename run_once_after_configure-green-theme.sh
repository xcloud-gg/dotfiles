#!/bin/sh
# First apply: pin the green palette when a DMS session is already running.
# Headless installs skip this; run `xcloud-dots theme green` after login.
set -eu

[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || exit 0
command -v dms >/dev/null 2>&1 || exit 0
[ -x "$HOME/.local/bin/xcloud-dots" ] || exit 0

"$HOME/.local/bin/xcloud-dots" theme green >/dev/null 2>&1 || exit 0
