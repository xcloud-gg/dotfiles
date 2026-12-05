#!/usr/bin/env bash
# Read-only health check for the loki Debian/Hyprland/Dux build. No sudo.
set -uo pipefail

if [ "$(hostname)" != "loki" ]; then
    echo "refusing: this checks the loki workstation only" >&2
    exit 1
fi

fail=0
pass() { printf 'PASS  %s\n' "$1"; }
skip() { printf 'SKIP  %s\n' "$1"; }
bad()  { printf 'FAIL  %s\n' "$1"; fail=1; }
check() {
    local name="$1"
    shift
    if "$@" >/dev/null 2>&1; then pass "$name"; else bad "$name"; fi
}

check "Hyprland 0.55.2" bash -c "hyprland --version | grep -q '0.55.2'"
check "DMS CLI" dms version
check "Chrome Dev" bash -c "google-chrome-unstable --version | grep -q 'Google Chrome'"
check "7zip" 7z i
check "fd-find" command -v fdfind
check "bat" command -v batcat
check "fzf" command -v fzf
check "btop" command -v btop
check "fastfetch" command -v fastfetch
check "nvme-cli" test -x /usr/sbin/nvme
check "smartctl" test -x /usr/sbin/smartctl
check "vulkaninfo" command -v vulkaninfo
check "VA-API iHD" bash -c "vainfo 2>/dev/null | grep -q iHD"
check "zram" bash -c "systemctl is-active --quiet zramswap && grep -q zram /proc/swaps"
check "Dux sources" test -f /etc/apt/sources.list.d/duxlabs.list
check "Chrome source" test -f /etc/apt/sources.list.d/google-chrome-dev.list
check "Quickshell pin" test -f /etc/apt/preferences.d/dux-quickshell
check "fd symlink" test -L "$HOME/.local/bin/fd"
check "bat symlink" test -L "$HOME/.local/bin/bat"

if [ -n "${XDG_RUNTIME_DIR:-}" ] && systemctl --user is-active --quiet dms; then
    pass "DMS user service active"
else
    skip "DMS user service (no graphical session)"
fi

if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && [ -n "${WAYLAND_DISPLAY:-}" ]; then
    if hyprctl getoption general:col.active_border 2>/dev/null | grep -q 'ff00ff00'; then
        pass "green active border"
    else
        bad "green active border"
    fi
    if hyprctl monitors 2>/dev/null | grep -q 'scale: 1.25'; then
        pass "display scale 1.25"
    else
        bad "display scale 1.25"
    fi
else
    skip "live Hyprland checks (no session env)"
fi

if systemctl is-active --quiet NetworkManager; then
    state=$(nmcli -t -f DEVICE,STATE device 2>/dev/null | awk -F: '$1=="wlp0s20f3"{print $2; exit}')
    if [ "$state" = "connected" ]; then
        pass "NetworkManager owns Wi-Fi (connected)"
    else
        bad "NetworkManager owns Wi-Fi (state=${state:-unknown})"
    fi
else
    bad "NetworkManager active"
fi

echo
if [ "$fail" -eq 0 ]; then
    echo "RESULT: PASS"
else
    echo "RESULT: FAIL"
fi
exit "$fail"
