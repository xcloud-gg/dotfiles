#!/bin/bash
# Create a writable recovery subvolume from the pre-Hyprland snapshot.
# Run from Debian rescue media. This script NEVER renames @rootfs and NEVER
# reboots; a failed run cannot leave the boot root missing.
set -euo pipefail

DEV="${DEV:-/dev/nvme0n1p2}"
SNAP="${SNAP:-@rootfs-pre-hyprland-20261205}"
MNT="${MNT:-/mnt/btrfs-recover}"

[ "$(id -u)" -eq 0 ] || { echo "run as root: sudo $0" >&2; exit 1; }

for tool in lsblk btrfs mountpoint; do
    command -v "$tool" >/dev/null || {
        echo "FATAL: required tool '$tool' is missing." >&2
        exit 1
    }
done

[ -b "$DEV" ] || { echo "FATAL: $DEV is not a block device." >&2; exit 1; }

# Require a successful mount inventory; an unknown state is fatal.
if ! MOUNTED="$(lsblk -no MOUNTPOINT "$DEV")"; then
    echo "FATAL: cannot inspect mounts for $DEV." >&2
    exit 1
fi
if [ -n "$MOUNTED" ]; then
    echo "FATAL: $DEV is mounted at: $MOUNTED" >&2
    echo "Boot rescue media and unmount it first." >&2
    exit 1
fi

mkdir -p "$MNT"
if mountpoint -q "$MNT"; then
    echo "FATAL: $MNT is already a mountpoint." >&2
    exit 1
fi

mount -o subvolid=5 "$DEV" "$MNT"
trap 'umount "$MNT" 2>/dev/null || true' EXIT

[ -d "$MNT/$SNAP" ] || {
    echo "FATAL: snapshot $SNAP not found; nothing was changed." >&2
    exit 1
}

STAMP="$(date +%Y%m%d-%H%M%S)"
RESTORE="@rootfs-recover-$STAMP"

btrfs subvolume snapshot "$MNT/$SNAP" "$MNT/$RESTORE"
[ -d "$MNT/$RESTORE" ] || {
    echo "FATAL: recovery subvolume was not created." >&2
    exit 1
}

# Prove the new root is writable and is a real subvolume.
touch "$MNT/$RESTORE/.recover-probe"
rm -f "$MNT/$RESTORE/.recover-probe"
btrfs subvolume show "$MNT/$RESTORE" >/dev/null

# Do not announce success until unmount succeeds.
if ! umount "$MNT"; then
    echo "FATAL: unmount failed; do not reboot." >&2
    echo "Recovery subvolume $RESTORE exists on $DEV." >&2
    exit 1
fi
trap - EXIT

echo "OK: writable recovery subvolume $RESTORE created on $DEV."
echo "@rootfs was NOT renamed and nothing was rebooted."
echo
echo "To boot it: reboot, press 'e' on the Debian GRUB entry, change"
echo "  rootflags=subvol=@rootfs"
echo "to"
echo "  rootflags=subvol=$RESTORE"
echo "then press F10. The old root remains available as @rootfs."
