#!/usr/bin/env bash
# Read-only health check for the loki Debian/Hyprland/Dux build. No sudo.
set -uo pipefail

if [ "$(hostname)" != "loki" ]; then
    echo "refusing: this checks the loki workstation only" >&2
    exit 1
fi

fail=0
skips=0
pass() { printf 'PASS  %s\n' "$1"; }
skip() { printf 'SKIP  %s\n' "$1"; skips=$((skips+1)); }
bad()  { printf 'FAIL  %s\n' "$1"; fail=1; }
check() {
    local name="$1"
    shift
    if "$@" >/dev/null 2>&1; then pass "$name"; else bad "$name"; fi
}

hyver="$(hyprland --version 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)+' | head -1)"
printf 'INFO  Hyprland version: %s\n' "${hyver:-unknown}"
if [ -n "$hyver" ] && awk -v v="$hyver" 'BEGIN{split(v,a,".");split("0.55.2",b,".");for(i=1;i<=3;i++){ai=a[i]+0;bi=b[i]+0;if(ai>bi)exit 0;if(ai<bi)exit 1}exit 0}'; then
    pass "Hyprland >= 0.55.2"
else
    bad "Hyprland >= 0.55.2 (found ${hyver:-none})"
fi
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
check "i2c-tools" test -x /usr/sbin/i2ctransfer
check "ddcutil" command -v ddcutil
check "i2c group" getent group i2c
check "i2c module load" test -f /etc/modules-load.d/xcloud-i2c.conf
check "ddcutil udev rule" test -f /usr/lib/udev/rules.d/60-ddcutil-i2c.rules
check "camera libcamera" dpkg -s libspa-0.2-libcamera
check "smartcard pcsc" bash -c "systemctl is-active --quiet pcscd.socket || systemctl is-active --quiet pcscd"
check "printer management" test -x /usr/libexec/cups-pk-helper-mechanism
check "Qt image formats" test -f /usr/lib/x86_64-linux-gnu/qt6/plugins/imageformats/libqwebp.so
check "zram" bash -c "systemctl is-active --quiet zramswap && grep -q zram /proc/swaps"
check "Dux sources" bash -c "grep -Eq '^deb .*dux' /etc/apt/sources.list.d/duxlabs.list"
check "Chrome source" bash -c "grep -q 'signed-by=' /etc/apt/sources.list.d/google-chrome-dev.list"
check "Quickshell pin" bash -c "grep -Eq 'Pin-Priority: *-1' /etc/apt/preferences.d/dux-quickshell"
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
    if hyprctl monitors 2>/dev/null | grep -q ' at 0x0'; then
        pass "internal panel pinned at 0x0"
    else
        bad "internal panel not at 0x0"
    fi
    if hyprctl monitors 2>/dev/null | grep -qE 'DP-[0-9]+|HDMI-A-[0-9]+'; then
        if dms ipc call brightness list 2>/dev/null | grep -q '(ddc)'; then
            pass "external display DDC brightness"
        else
            bad "external display DDC brightness"
        fi
    else
        skip "external display DDC brightness (no external output)"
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
if [ "$fail" -ne 0 ]; then
    echo "RESULT: FAIL"
elif [ "$skips" -gt 0 ]; then
    echo "RESULT: PASS_WITH_SKIPS ($skips skipped — material checks not run)"
else
    echo "RESULT: PASS"
fi
exit "$fail"
