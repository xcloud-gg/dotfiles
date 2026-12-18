---
name: Debian Hyprland Build
description: Use when explicitly rebuilding, updating, or repairing the Debian 13 + Hyprland 0.55 + Dux 2.1 workstation on loki — backports/Dux/Google repos, DMS setup, NetworkManager handoff, X13 hardware, green borders, and recovery.
metadata:
  opencode/autoinvoke: false
---

# Debian Hyprland build (loki)

Use this when rebuilding, upgrading, or repairing **this** workstation. It is not
a generic Hyprland guide.

## Facts

- Debian 13.8 trixie, btrfs root, ThinkPad X13 Yoga Gen 2, i5-1135G7 / Iris Xe,
  1920x1200 touch + Wacom pen, Intel AX201.
- External display: Philips BDM3270 on `DP-2` (2560x1440@60, scale 1) to the
  right of `eDP-1`; HDMI audio works; DMS DDC brightness needs the i2c/udev
  setup in `references/packages.md`.
- Hyprland 0.55.2 + Quickshell 0.3.0 + uwsm from `trixie-backports`.
- Dux/DMS 2.1.2 from the signed Dux OBS `Debian_13` repo.
- **tuigreet** is the verified fallback; **dux-greeter** is the default and was
  verified on 2026-12-05. Known-good greeter configs live at
  `/etc/greetd/config.toml.{tuigreet,dms-greeter}`.
- Google Chrome Dev from Google's signed repo.
- NetworkManager owns Wi-Fi after the atomic handoff; the migration-time
  `/etc/network/interfaces.pre-nm` was removed after the successful NM cold boot
  (see Pitfalls). A future rebuild handoff recreates and removes it the same way.
- TLP battery limits 75/80; zram 25%; snapshot
  `@rootfs-pre-hyprland-20261205`.

## Preflight (read-only)

```sh
hostname                       # must be loki
findmnt -no TARGET,SOURCE,FSTYPE / /boot/efi
btrfs subvolume list /
systemctl --user is-active dms
hyprctl monitors
dms doctor
```

Never print `/etc/network/interfaces`: it contains the Wi-Fi PSK.

## Build order

1. **Snapshot / recovery.** Prefer the existing snapshot. Recovery is
   `scripts/restore-snapshot.sh` (no rename; creates a writable recovery
   subvolume). Run it from rescue media; boot the recovery subvolume via the
   one-time GRUB `rootflags=subvol=...` edit.
2. **Apt sources.** Debian trixie + updates + security with
   `main contrib non-free non-free-firmware`; `trixie-backports`; Dux OBS
   `home:duxlabs-dev:dux-repo` and `home:duxlabs-dev:dms` for `Debian_13`;
   Google Chrome `stable` with `signed-by`.
   - Pin `quickshell`/`quickshell-git` origin `download.opensuse.org` to `-1`;
     use Debian backports 0.3.0.
   - Dux key fingerprint `0AB8 4258 D654 8122 BBE6 231F 4691 CFF5 A73F 311C`.
3. **Packages.** Install the driver/dev/CLI set in
   `references/packages.md` (`apt-get install -t trixie-backports <set>` where
   the set names backports). Use `7zip`, not `p7zip-full`. `fd-find` opens as
   `fdfind` and `bat` as `batcat`; then symlink:
   ```sh
   ln -s "$(command -v fdfind)" ~/.local/bin/fd
   ln -s "$(command -v batcat)" ~/.local/bin/bat
   ```
4. **DMS/Hyprland and external display support.**
   ```sh
   dms setup headless --compositor hyprland --terminal kitty --skip-existing
   ```
   Then keep the X13 overrides in the chezmoi-managed host profile
   `~/.local/share/chezmoi/dot_config/hypr/xcloud/hardware.lua.tmpl`
   (rendered to `~/.config/hypr/xcloud/hardware.lua`, required after the
   `dms.*` lines): eDP-1 1920x1200@60 scale 1.25 pinned at `0x0`, `kb_layout =
   "no"`, touch/tablet output eDP-1. DMS `outputs.lua` places external displays
   (DP-2/HDMI) to the right; never use `position = "auto"` for eDP-1 or an
   external display pushes the panel to 4096x0.
   For DMS external-monitor brightness/DDC, install `i2c-tools ddcutil`, create
   the `i2c` group, add `xcloud`/`marius`, persist `i2c-dev`, and reload udev as
   in `references/packages.md`; confirm `/dev/i2c-*` gets `group i2c rw` plus
   the active-seat `uaccess` ACL, then restart `dms.service` if needed. Verify
   `ddcutil detect`, `dms ipc call brightness list` (`ddc:i2c-N`), and
   `dms doctor` (`I2C/DDC: 1 monitor(s) detected`).
5. **Green borders.** Keep this after all `require("dms.*")` lines:
   ```lua
   hl.config({
       general = { col = {
           active_border = "rgb(00ff00)",
           inactive_border = "rgb(006600)",
       } },
       group = { col = {
           border_active = "rgb(00ff00)",
           border_inactive = "rgb(006600)",
           border_locked_active = "rgb(00ff00)",
           border_locked_inactive = "rgb(006600)",
       } },
   })
   ```
   Verify with `hyprland --verify-config`, `hyprctl reload`, and
   `hyprctl getoption general:col.active_border` (`ff00ff00`). Re-check after a
   DMS wallpaper change.
6. **Chrome Dev.** Pre-create `/etc/default/google-chrome-unstable`:
   ```sh
   repo_add_once="false"
   repo_reenable_on_distupgrade="false"
   ```
   Use a single signed source file (do not let postinst create a second one):
   ```sh
   deb [arch=amd64 signed-by=/etc/apt/keyrings/google-chrome.gpg] https://dl.google.com/linux/chrome/deb/ stable main
   ```
   Key fingerprint `EB4C 1BFD 4F04 2F6D DDCC EC91 7721 F63B D38B 4796`.
   Install `google-chrome-unstable`; the user desktop override adds
   `--ozone-platform-hint=auto --password-store=gnome-libsecret`.
7. **NetworkManager handoff.** Install the script first — the build order
   references it at `/usr/local/sbin/` but never installs it
   (`<skill-dir>` = `~/.config/opencode/skills/debian-hyprland-build`):
   ```sh
   sudo install -m 0755 <skill-dir>/scripts/nm-handoff.sh /usr/local/sbin/nm-handoff.sh
   ```
   The handoff must be atomic because dropping Wi-Fi can also drop remote model
   inference:
   ```sh
   sudo systemd-run --on-active=60s --unit=nm-handoff --collect \
     /usr/local/sbin/nm-handoff.sh apply
   ```
   It stops ifupdown, moves `/etc/network/interfaces` to
   `interfaces.pre-nm` (0600), starts NM, and restarts DMS. Then the operator
   connects via `nmtui` or the DMS control center and enters the PSK. Never
   disable `wpa_supplicant.service`; it is the D-Bus supplicant NM uses.
   Rollback: `sudo /usr/local/sbin/nm-handoff.sh rollback`. It refuses if
   `interfaces.pre-nm` is gone and leaves NM untouched. On failure it restores
   the NM-managed loopback config, restarts NM, keeps `.pre-nm`, waits for
   Wi-Fi, and exits nonzero; on success it removes `.pre-nm`.
   Log: `/var/log/nm-handoff.log`.
8. **Verify.** `scripts/verify.sh` (read-only, no sudo). Then update (or
   create) `~/hyprland-setup/README.md` and `PLAN.md` in the same directory
   (`mkdir -p ~/hyprland-setup` first; the parent directory is absent until
   this step creates it).

## Pitfalls

- `apt install -t trixie-backports` can upgrade dependencies; if
  `gir1.2-atk-1.0` conflicts, install `gir1.2-atk-1.0/trixie-backports`.
- The OBS Quickshell package is deprecated; keep the Debian pin.
- `dms setup` owns `dms/*.lua`; put shared custom input/borders in
  `hyprland.lua` **after** the requires, machine hardware in
  `dot_config/hypr/xcloud/hardware.lua.tmpl`, and custom binds in
  `dms/binds-user.lua`.
- `dms setup` skips non-empty files; back up before forcing.
- Dux greeter is default and verified; restore
  `/etc/greetd/config.toml.tuigreet` and restart `greetd` if a future update
  breaks it.
- Fingerprint support remains installed for future users; no print is enrolled
  and PAM is disabled. Enroll with `fprintd-enroll` and enable PAM only after
  `fprintd-verify` succeeds.
- `thermald` is disabled (unsupported platform); TLP handles power.
  `power-profiles-daemon` conflicts with TLP; do not install it.
- `i2c-tools`' udev rule sets `GROUP="i2c", MODE="0660"` but Debian does not
  create the `i2c` group on install; create it and add desktop users, and rely
  on `ddcutil`'s `uaccess` rule for the active seat session. Without this DMS
  reports `I2C/DDC: No monitors detected` and external brightness is missing.
- The old `/etc/network/interfaces.pre-nm` was removed after the successful NM
  cold boot. Treat read-only system snapshots as root-only: they can still
  contain the pre-migration network configuration.
- Chrome's postinst adds a repo only when `/etc/default/google-chrome-unstable`
  says so; always verify `apt-get update` after a Chrome upgrade.

## References

- `references/packages.md` — exact package sets and source lines.
- `scripts/verify.sh` — read-only health check.
- `scripts/nm-handoff.sh` — atomic NM apply/rollback/status.
- `scripts/restore-snapshot.sh` — no-rename recovery subvolume.
- `~/hyprland-setup/README.md` — operator-facing guide.
