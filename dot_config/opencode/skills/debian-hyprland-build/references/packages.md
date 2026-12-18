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
```

Verified versions: Hyprland 0.55.2, Quickshell 0.3.0, uwsm 0.26.7,
xdg-desktop-portal-hyprland 1.4.1.

## Dux packages

From the Dux OBS `Debian_13` repo:

```text
dms dux-greeter dux-search matugen dgop
```

`dms` 2.1.2; `dux-greeter` 2.1.2; `dux-search` 2.1.1; `matugen` 4.0.0.

## Stable baseline

Drivers / diagnostics:

```text
intel-gpu-tools mesa-utils vulkan-tools smartmontools nvme-cli
lm-sensors upower
```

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
