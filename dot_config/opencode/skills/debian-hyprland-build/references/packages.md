# Package and source reference

## Apt sources

`/etc/apt/sources.list`:

```text
deb http://deb.debian.org/debian trixie main contrib non-free non-free-firmware
deb http://deb.debian.org/debian trixie-updates main contrib non-free non-free-firmware
deb http://security.debian.org/debian-security trixie-security main contrib non-free non-free-firmware
```

`/etc/apt/sources.list.d/trixie-backports.list`:

```text
deb http://deb.debian.org/debian trixie-backports main contrib non-free non-free-firmware
```

`/etc/apt/sources.list.d/duxlabs.list` (key
`/etc/apt/keyrings/duxlabs.gpg`, fingerprint
`0AB8 4258 D654 8122 BBE6 231F 4691 CFF5 A73F 311C`):

```text
deb [signed-by=/etc/apt/keyrings/duxlabs.gpg] https://download.opensuse.org/repositories/home:/duxlabs-dev:/dux-repo/Debian_13/ /
deb [signed-by=/etc/apt/keyrings/duxlabs.gpg] https://download.opensuse.org/repositories/home:/duxlabs-dev:/dms/Debian_13/ /
```

`/etc/apt/sources.list.d/google-chrome-dev.list` (key
`/etc/apt/keyrings/google-chrome.gpg`, fingerprint
`EB4C 1BFD 4F04 2F6D DDCC EC91 7721 F63B D38B 4796`):

```text
deb [arch=amd64 signed-by=/etc/apt/keyrings/google-chrome.gpg] https://dl.google.com/linux/chrome/deb/ stable main
```

`/etc/apt/preferences.d/dux-quickshell`:

```text
Package: quickshell quickshell-git
Pin: origin download.opensuse.org
Pin-Priority: -1
```

## Backports packages

Installed with `-t trixie-backports`:

```text
hyprland uwsm quickshell xdg-desktop-portal-hyprland hyprland-guiutils
linux-image-amd64 linux-headers-amd64
firmware-linux firmware-linux-nonfree firmware-misc-nonfree
firmware-intel-graphics firmware-intel-misc firmware-iwlwifi
alsa-ucm-conf
```

Verified versions: Hyprland 0.55.2, Quickshell 0.3.0, uwsm 0.26.7,
xdg-desktop-portal-hyprland 1.4.1, linux-image/headers 7.3.4, Intel/Linux
firmware 20261019, alsa-ucm-conf 1.2.16.1. Keep the backports kernel and
firmware together (the newer Intel display/audio firmware needs the newer
kernel) and install the headers so out-of-tree modules such as evdi can build.

## Dux packages

From the Dux OBS `Debian_13` repo:

```text
dms dux-greeter dux-search matugen dgop
```

`dms` 2.1.2; `dux-greeter` 2.1.2; `dux-search` 2.1.1; `matugen` 4.0.0.

## Stable baseline

Hardware / drivers:

```text
firmware-sof-signed alsa-ucm-conf
intel-media-va-driver-non-free libva2 libva-drm2 libva-wayland2 vainfo
mesa-va-drivers mesa-vulkan-drivers
libwacom9 libwacom-bin iio-sensor-proxy brightnessctl
libspa-0.2-libcamera
pcscd libccid pcsc-tools
fprintd libpam-fprintd
i2c-tools ddcutil
```

Diagnostics:

```text
intel-gpu-tools mesa-utils vulkan-tools smartmontools nvme-cli
lm-sensors upower
```

Normal desktop support (DMS optional features):

```text
cups cups-pk-helper qt6-image-formats-plugins khal
```

`cups` + `cups-pk-helper` enable DMS printer management, the Qt 6 image format
plugins add WebP/TIFF/ICNS/TGA previews and wallpapers, and `khal` feeds the
calendar widget. `power-profiles-daemon` is deliberately not installed because
it conflicts with TLP; TLP owns the power profile and battery limits.

Build / Python:

```text
build-essential cmake meson ninja-build pkg-config
python3-dev python3-pip python3-venv
```

CLI / developer:

```text
ripgrep fd-find fzf bat eza tree unzip zip 7zip
neovim tmux btop fastfetch shellcheck ffmpeg jq yq
git curl pciutils usbutils
```

Chrome Dev:

```text
google-chrome-unstable
```

Fingerprint support remains installed for future users; no print is enrolled and
PAM is disabled. Enroll later with `fprintd-enroll`, verify with
`fprintd-verify`, then enable PAM. The Dux-greeter fallback is
`/etc/greetd/config.toml.tuigreet`; the Dux config is
`/etc/greetd/config.toml.dms-greeter`.

Deliberately excluded: Node/npm (Debian's is old; use a version manager),
Docker, LibreOffice, flatpak, extra browsers.

## Debian name notes

- `fd-find` installs `fdfind`; symlink `~/.local/bin/fd`.
- `bat` installs `batcat`; symlink `~/.local/bin/bat`.
- `7zip` is the real package; `p7zip-full` is transitional.
- `libva-utils` is not in trixie; `vainfo` comes from the `vainfo` package.
- `adw-gtk3` and `kimageformats` are not packaged in trixie; skip them.
- `qt6-image-formats-plugins` is the Debian package for Qt 6 WebP/TIFF/ICNS/TGA.

## External display support (loki)

- Video and audio use the in-tree Intel `i915` driver and `iHD` VA-API. The
  external Philips BDM3270 is on `DP-2` at 2560x1440@60, scale 1, to the right
  of `eDP-1` at 1536x0; `aplay -l` shows `HDMI1 [PHL BDM3270]`.
- DMS owns external output placement/profile selection (`outputs.lua`, auto
  profiles in `monitors.json`). Keep `eDP-1` pinned at `0x0` in the host
  template: `position = "auto"` moves the panel to 4096x0 when DP-2 is present.
- DMS external-monitor brightness uses its built-in DDC/CI backend on
  `/dev/i2c-*`. On Debian install `i2c-tools ddcutil`, create the group that
  i2c-tools' udev rule expects, and make sure `i2c-dev` loads at boot:
  ```sh
  sudo apt-get install -y --no-install-recommends i2c-tools ddcutil
  sudo groupadd -f i2c
  sudo usermod -aG i2c xcloud
  sudo usermod -aG i2c marius
  printf 'i2c-dev\n' | sudo tee /etc/modules-load.d/xcloud-i2c.conf
  sudo modprobe i2c-dev
  sudo udevadm control --reload-rules
  sudo udevadm trigger --subsystem-match=i2c-dev
  ```
  `i2c-tools` ships `/usr/lib/udev/rules.d/60-i2c-tools.rules`
  (`GROUP="i2c", MODE="0660"`) and `ddcutil` ships
  `60-ddcutil-i2c.rules` (`TAG+="uaccess"` for the active seat user), so the
  running desktop gets access without a re-login. Restart DMS once after the
  permission change if its udev rescan did not pick up the monitor:
  ```sh
  systemctl --user restart dms.service
  ```
- Verify:
  ```sh
  getfacl /dev/i2c-*             # group i2c rw; active seat user rw ACL
  ddcutil detect                # Display 1: PHL BDM3270 on card0-DP-2
  dms ipc call brightness list  # lists ddc:i2c-14 (ddc)
  dms doctor                    # I2C/DDC: 1 monitor(s) detected
  ```

## NetworkManager handoff

`/usr/local/sbin/nm-handoff.sh apply`:

- `ifdown wlp0s20f3`, kill the per-interface supplicant/dhcp client only.
- Move `/etc/network/interfaces` to `interfaces.pre-nm` at 0600.
- Write a loopback-only `interfaces`.
- Enable/start NetworkManager; unblock radio; restart DMS as `xcloud`.
- User connects via `nmtui` or DMS and enters the PSK.

`rollback` refuses if `interfaces.pre-nm` is missing (leaving NM untouched). On
`ifup` failure or an IPv4 timeout it restores the NM-managed loopback config,
restarts NM, keeps `.pre-nm`, waits for Wi-Fi, and exits nonzero; on success it
removes `.pre-nm`. The script never prints the PSK. Do not disable
`wpa_supplicant.service`; NM uses it over D-Bus.

## Recovery

`../scripts/restore-snapshot.sh` creates a writable
`@rootfs-recover-<timestamp>` from `@rootfs-pre-hyprland-20261205` and leaves
`@rootfs` untouched. Boot it with a one-time GRUB edit:
`rootflags=subvol=@rootfs-recover-<timestamp>`.
