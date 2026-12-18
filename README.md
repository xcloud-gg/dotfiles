# xCloud dotfiles

Canonical desktop dotfiles for the **xCloud** fleet, managed with
[chezmoi](https://chezmoi.io): `dot_` maps to a dotfile in `$HOME`
(`dot_config/hypr/hyprland.lua` → `~/.config/hypr/hyprland.lua`).

The supported fleet uses the same Debian 13 + Hyprland (Lua) + Dux/DMS
baseline; hardware and GPU details are rendered per host by chezmoi.

| Host | Role | Hardware / GPU | Host overrides |
|---|---|---|---|
| **loki** | operator workstation | ThinkPad X13 Yoga Gen 2, Intel Iris Xe (`iHD`) | `eDP-1` 1920x1200 at 1.25 scale, touch/pen, `kb_layout = "no"` |
| **thor** | operator desktop / aiOS GPU node | NVIDIA RTX 3080, 595 open modules | Hyprland/DMS output defaults, NVIDIA Wayland/GBM env |

| Component | Version | Source |
|---|---|---|
| Debian | 13.8 trixie | installed |
| Hyprland | 0.55.2 | `trixie-backports` |
| Quickshell | 0.3.0 | `trixie-backports` |
| uwsm | 0.26.7 | `trixie-backports` |
| Dux / DMS | 2.1.2 | Dux OBS `Debian_13` |
| kitty, GTK 3/4, Qt 6 | distro | Debian |

The whole UI is tinted green: the DMS Matugen seed is pinned to `#00FF00`
(scheme-vibrant, Material spec 2025), and window borders are literal `#00FF00`.
See [docs/THEME.md](docs/THEME.md). Hotkeys are in
[docs/HOTKEYS.md](docs/HOTKEYS.md), including `Super + Alt + H` for the
on-screen cheatsheet and `Super + Alt + K` to edit user binds.

The repository previously held the X11/i3 rice for fenrir/baldr/thor, together
with a netinst preseed and `run_once_*` provisioning scripts. That tree was
replaced on 2026-12-05; history is preserved in git.

## Host profiles

Machine-specific settings are kept out of the shared `hyprland.lua` and
rendered from `.chezmoi.hostname`:

| Template | Target | What it sets |
|---|---|---|
| `dot_config/hypr/xcloud/hardware.lua.tmpl` | `~/.config/hypr/xcloud/hardware.lua` | Monitors, touch/tablet outputs, keyboard layout. `loki`: `eDP-1` + touch + `no`; `thor`: desktop defaults |
| `dot_config/uwsm/env.tmpl` | `~/.config/uwsm/env` | Session environment. `loki`: `LIBVA_DRIVER_NAME=iHD`; `thor`: `GBM_BACKEND=nvidia-drm`, `__GLX_VENDOR_LIBRARY_NAME=nvidia`, `NVD_BACKEND=direct` |

Unknown hosts get the shared defaults with no machine-specific overrides. Add a
new host by extending the branches in those two templates; keep shared desktop
settings in `hyprland.lua` and `binds.lua`.

## Layout

| Path | Target |
|---|---|
| `dot_bashrc`, `dot_gitconfig` | `~/.bashrc`, `~/.gitconfig` |
| `dot_config/hypr/hyprland.lua` | main Hyprland config (borders, window rules, module loading) |
| `dot_config/hypr/xcloud/binds.lua` | xCloud hotkeys, loaded before `dms.binds-user` |
| `dot_config/hypr/xcloud/hardware.lua.tmpl` | host-rendered hardware overrides |
| `dot_config/kitty/kitty.conf` | kitty base config |
| `dot_config/gtk-3.0/gtk.css`, `dot_config/gtk-4.0/gtk.css` | import DMS's generated palette |
| `dot_config/qt6ct/qt6ct.conf.tmpl` | point Qt 6 at the generated Matugen scheme |
| `dot_config/uwsm/env.tmpl` | host-rendered session environment |
| `dot_config/systemd/user/hyprland-session.target` | session target for `graphical-session.target` |
| `dot_config/opencode/` | `~/.config/opencode/` — agents, skills, commands, config |
| `dot_config/opencode/create_private_cli.json` | OpenCode TUI settings (`matrix`, dark), created if absent |
| `dot_local/bin/executable_xcloud-dots` | `xcloud-dots` helper |
| `dot_config/mimeapps.list`, `dot_config/user-dirs.*` | XDG defaults |

### Ownership

DMS and Matugen own `~/.config/hypr/dms/*.lua`, `~/.config/dms/*`, and the
generated palettes (`kitty/dank-*`, `gtk-*/dank-colors.css`,
`qt6ct/colors/matugen.conf`, `dgop/colors.json`). They are deliberately not
managed by chezmoi, so `dms setup`, the keybind editor and wallpaper changes are
never reverted by an apply. chezmoi ships only the toolkit wiring: `gtk.css`
imports the generated GTK palette, and `qt6ct.conf` selects it under
`QT_QPA_PLATFORMTHEME=qt6ct` (Fusion). Shared custom config lives in
`hyprland.lua` (after the `dms.*` requires) and `hypr/xcloud/binds.lua`;
machine-specific config lives in the templates under `hypr/xcloud/` and
`uwsm/`; personal keybinds stay in `dms/binds-user.lua`.

`dot_gitconfig` contains only the `gh` credential helper. Applying it replaces
`~/.gitconfig`, so set `user.name`, `user.email`, and any signing configuration
again on a new machine (or drop the file from the source if git identity is
managed elsewhere).

## Quick commands

```sh
xcloud-dots apply              # apply the chezmoi source (including local edits)
xcloud-dots update             # fetch origin/main, then apply (clean local commits included)
xcloud-dots theme green        # pin #00FF00 (scheme-vibrant, spec 2025)
xcloud-dots theme wallpaper    # clear the seed and follow the wallpaper
xcloud-dots theme '#22CC88'    # any seed color
xcloud-dots theme status       # current settings and accent
xcloud-dots hotkeys            # Hyprland cheatsheet
xcloud-dots edit               # edit binds-user.lua
xcloud-dots doctor             # DMS + Hyprland + theme checks
```

## Install

Prerequisites: Hyprland, DMS, uwsm, and a terminal are already installed. A new
Debian 13 host needs the desktop stack (and, on NVIDIA hosts, the NVIDIA 595
open-module driver) provisioned first, then run DMS setup once so
`~/.config/hypr/dms/*.lua` exists. Apply the dotfiles for the current user:

```sh
bash <(curl -fsSL https://raw.githubusercontent.com/xcloud-gg/dotfiles/main/install.sh) dotfiles
```

or directly:

```sh
chezmoi init --apply xcloud-gg/dotfiles
```

Both run `chezmoi apply`, which renders the host profile for the machine's
hostname. The `install.sh` dotfiles mode also pins the green seed when a live
DMS session is detected; with a bare `chezmoi init --apply`, run
`xcloud-dots theme green` after login (or use the quick commands above).
Log out and back in (uwsm session) to pick up everything.
`hyprland --verify-config` is a quick syntax check, and `tests/verify.sh` is a
read-only repository check.

`install.sh` also keeps the `operator` and `agent-host` modes used for xCloud
machines; they are independent of the desktop dotfiles.

## What is deliberately not here

- `~/.config/gh/`, `~/.ssh/`, `~/.gnupg/` — credentials and keys.
- Chrome profiles (`~/.config/google-chrome-*`), `~/.config/dconf`, PulseAudio
  state — machine-local runtime data.
- `~/.config/opencode/service.json` — local auth/state (ignored by the
  directory's `.gitignore`).
- `~/hyprland-setup/` — host build notes and recovery scripts, kept separately.

Never commit secrets. When adding a new file, check it for tokens or local
machine state first.
