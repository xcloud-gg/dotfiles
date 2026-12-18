#!/bin/bash
# Atomic NetworkManager handoff for loki. Run from a root shell or via
# systemd-run so a dropped Wi-Fi link cannot interrupt the transition.
# Never prints the Wi-Fi PSK.
set -euo pipefail

IF="${IF:-wlp0s20f3}"
IFACE="${IFACE:-/etc/network/interfaces}"
PRE="${PRE:-/etc/network/interfaces.pre-nm}"
NM_STATE="${NM_STATE:-/etc/network/interfaces.nm-state}"
LOG="${LOG:-/var/log/nm-handoff.log}"
SYSTEMCTL="${SYSTEMCTL:-systemctl}"
NMCLI="${NMCLI:-nmcli}"
IFUP="${IFUP:-ifup}"
IFDOWN="${IFDOWN:-ifdown}"
IP="${IP:-ip}"
RUNUSER="${RUNUSER:-runuser}"
VERIFY_SECS="${VERIFY_SECS:-15}"
TEST_MODE="${TEST_MODE:-0}"

# Logging belongs to the mutating branches only, so status/usage output keeps
# reaching the terminal (sweep 2026-12-08).
need_root() {
    if [ "$TEST_MODE" != "1" ] && [ "$(id -u)" -ne 0 ]; then
        echo "run as root" >&2
        exit 1
    fi
}

restart_dms() {
    "$RUNUSER" -u xcloud -- env \
        XDG_RUNTIME_DIR=/run/user/1000 \
        DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
        systemctl --user restart dms || true
}

wait_ipv4() {
    local i
    for i in $(seq 1 "$VERIFY_SECS"); do
        if "$IP" -4 addr show "$IF" 2>/dev/null | grep -q 'inet '; then
            return 0
        fi
        sleep 1
    done
    return 1
}

restore_ifupdown() {
    "$SYSTEMCTL" disable --now NetworkManager >/dev/null 2>&1 || true
    if [ -f "$PRE" ]; then
        mv -f "$PRE" "$IFACE"
        chmod 600 "$IFACE"
    fi
    if ! "$IFUP" "$IF"; then
        echo "ERROR: ifup failed during apply rollback" >&2
        return 1
    fi
    if ! wait_ipv4; then
        echo "ERROR: ifup obtained no IPv4 during apply rollback" >&2
        return 1
    fi
}

APPLYING=0
on_error() {
    rc=$?
    if [ "$APPLYING" -eq 1 ] && [ "$rc" -ne 0 ]; then
        echo "apply failed (rc=$rc); restoring ifupdown" >&2
        restore_ifupdown || true
    fi
    exit "$rc"
}
trap on_error EXIT

case "${1:-}" in
status)
    "$SYSTEMCTL" is-enabled NetworkManager wpa_supplicant networking 2>&1 || true
    "$SYSTEMCTL" is-active NetworkManager wpa_supplicant networking 2>&1 || true
    "$NMCLI" -t -f DEVICE,TYPE,STATE device 2>&1 || true
    ls -l "$IFACE" "$PRE" 2>&1 || true
    ;;
apply)
    need_root
    if [ "$TEST_MODE" != "1" ]; then
        if "$SYSTEMCTL" is-active --quiet NetworkManager &&
           "$NMCLI" -t -f DEVICE,STATE device 2>/dev/null | grep -q "^$IF:connected$"; then
            echo "refusing: NetworkManager already owns Wi-Fi" >&2
            exit 1
        fi
        if ! grep -qE "^[[:space:]]*iface[[:space:]]+$IF[[:space:]]" "$IFACE"; then
            echo "refusing: $IFACE has no $IF stanza" >&2
            exit 1
        fi
    fi
    [ ! -e "$PRE" ] || {
        echo "already applied: $PRE exists" >&2
        exit 1
    }

    exec >>"$LOG" 2>&1
    APPLYING=1
    "$IFDOWN" "$IF" || true
    pkill -f "wpa_supplicant.*-i *$IF" || true
    pkill -f "dhcpcd.*$IF" || true
    pkill -f "dhclient.*$IF" || true

    mv "$IFACE" "$PRE"
    chmod 600 "$PRE"
    cat > "$IFACE" <<'EOF'
source /etc/network/interfaces.d/*
auto lo
iface lo inet loopback
EOF
    chmod 600 "$IFACE"

    "$SYSTEMCTL" enable --now NetworkManager
    rfkill unblock wifi || true
    "$NMCLI" radio wifi on || true

    restart_dms

    APPLYING=0
    trap - EXIT
    "$NMCLI" -t -f DEVICE,TYPE,STATE device || true
    echo "APPLY COMPLETE. Connect with nmtui or the DMS Control Center and enter the Wi-Fi PSK."
    echo "Rollback: $0 rollback"
    ;;
rollback)
    need_root
    if [ ! -f "$PRE" ]; then
        echo "rollback refused: no $PRE; NetworkManager left untouched." >&2
        exit 1
    fi

    exec >>"$LOG" 2>&1
    # Preserve both configurations until ifupdown actually gets an IPv4.
    cp -a "$IFACE" "$NM_STATE"
    chmod 600 "$NM_STATE"
    cp -a "$PRE" "$IFACE"
    chmod 600 "$IFACE"

    "$SYSTEMCTL" disable --now NetworkManager
    if "$IFUP" "$IF" && wait_ipv4; then
        rm -f "$NM_STATE" "$PRE"
        restart_dms
        echo "ROLLBACK COMPLETE."
        exit 0
    fi

    # Failed rollback: put the NM-managed configuration back and restart NM.
    echo "rollback failed; restoring NetworkManager configuration" >&2
    cp -a "$NM_STATE" "$IFACE"
    chmod 600 "$IFACE"
    rm -f "$NM_STATE"
    "$SYSTEMCTL" enable --now NetworkManager || true

    nm_up=0
    for _ in $(seq 1 20); do
        if "$NMCLI" -t -f DEVICE,STATE device 2>/dev/null | grep -q "^$IF:connected$"; then
            nm_up=1
            break
        fi
        sleep 1
    done
    restart_dms
    if [ "$nm_up" -eq 1 ]; then
        echo "rollback failed; NetworkManager restored and Wi-Fi reconnected." >&2
    else
        echo "rollback failed; NetworkManager restored but Wi-Fi is not connected." >&2
    fi
    exit 1
    ;;
*)
    echo "usage: $0 apply|rollback|status" >&2
    exit 2
    ;;
esac
