# xcloud-gg/dotfiles

Live dotfiles for **loki**, the operator's Debian 13 workstation:

| Component | Version | Source |
|---|---|---|
| Debian | 13.8 trixie | installed |
| Hyprland | 0.55.2 | `trixie-backports` |
| Quickshell | 0.3.0 | `trixie-backports` |
| uwsm | 0.26.7 | `trixie-backports` |
| Dux / DMS | 2.1.2 | Dux OBS `Debian_13` |
| kitty, GTK 3/4, Qt 6 | distro | Debian |

The desktop is Hyprland (Lua config) with the Dux Modular Shell (DMS). The
ThinkPad X13 Yoga panel (`eDP-1`, 1920x1200 at 1.25 scale) and Norwegian
keyboard layout are set in `hyprland.lua` after the `dms.*` requires.

The whole UI is tinted green: the DMS Matugen seed is pinned to `#00FF00`
(scheme-vibrant, Material spec 2025), and window borders are literal `#00FF00`.
See [docs/THEME.md](docs/THEME.md). Hotkeys are in
[docs/HOTKEYS.md](docs/HOTKEYS.md), including `Super + Alt + H` for the
on-screen cheatsheet and `Super + Alt + K` to edit user binds.

This repository used to hold the X11/i3 rice for fenrir/baldr/thor, together
with a netinst preseed and `run_once_*` provisioning scripts. That tree was
replaced on 2026-12-05; history is preserved in git.

## Layout

Managed with [chezmoi](https://chezmoi.io): `dot_` maps to a dotfile in
`$HOME` (`dot_config/hypr/hyprland.lua` → `~/.config/hypr/hyprland.lua`).

| Path | Target |
|---|---|
| `dot_bashrc`, `dot_gitconfig` | `~/.bashrc`, `~/.gitconfig` |
| `dot_config/hypr/hyprland.lua` | main Hyprland config (hardware, borders, module loading) |
| `dot_config/hypr/xcloud/binds.lua` | xcloud hotkeys, loaded before `dms.binds-user` |
| `dot_config/kitty/kitty.conf` | kitty base config |
| `dot_config/gtk-3.0/gtk.css`, `dot_config/gtk-4.0/gtk.css` | import DMS's generated palette |
| `dot_config/qt6ct/qt6ct.conf.tmpl` | point Qt 6 at the generated Matugen scheme |
| `dot_config/uwsm/env` | `~/.config/uwsm/env` — session environment |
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
`QT_QPA_PLATFORMTHEME=qt6ct` (Fusion). Custom config lives in `hyprland.lua`
(after the `dms.*` requires) and `hypr/xcloud/binds.lua`; personal keybinds stay
in `dms/binds-user.lua`.

`dot_gitconfig` contains only the `gh` credential helper. Applying it replaces
`~/.gitconfig`, so set `user.name`, `user.email`, and any signing configuration
again on a new machine (or drop the file from the source if git identity is
managed elsewhere).

## Quick commands

```sh
xcloud-dots apply              # apply the chezmoi source (including local edits)
xcloud-dots update             # fetch origin/main, refuse dirty/ahead, then apply
xcloud-dots theme green        # pin #00FF00 (scheme-vibrant, spec 2025)
xcloud-dots theme wallpaper    # clear the seed and follow the wallpaper
xcloud-dots theme '#22CC88'    # any seed color
xcloud-dots theme status       # current settings and accent
xcloud-dots hotkeys            # Hyprland cheatsheet
xcloud-dots edit               # edit binds-user.lua
xcloud-dots doctor             # DMS + Hyprland + theme checks
```

## Install

Prerequisites: Hyprland, DMS, uwsm, and a terminal are already installed (see
`~/hyprland-setup/README.md` on loki, or run the DMS setup first so
`~/.config/hypr/dms/*.lua` exists). Then:

```sh
bash <(curl -fsSL https://raw.githubusercontent.com/xcloud-gg/dotfiles/main/install.sh) dotfiles
```

or directly:

```sh
chezmoi init --apply xcloud-gg/dotfiles
```

Both run `chezmoi apply`. The `install.sh` dotfiles mode also pins the green
seed when a live DMS session is detected; with a bare `chezmoi init --apply`,
run `xcloud-dots theme green` after login (or use the quick commands above).
Log out and back in (uwsm session) to pick up everything.
`hyprland --verify-config` is a quick syntax check, and `tests/verify.sh` is a
read-only repository check. Two more checks run by hand: `tests/models-smoke.sh`
sends one real request per pinned chat model and records the result, and
`tests/advisor-menu-tui.sh` drives a real TUI in tmux to check the Advisor
palette menu. Run the first after changing a model and the second after changing
the menu.

`install.sh` also keeps the `operator` and `agent-host` modes used for xCloud
machines; they are independent of the desktop dotfiles.

## What is deliberately not here

- `~/.config/gh/`, `~/.ssh/`, `~/.gnupg/` — credentials and keys.
- Chrome profiles (`~/.config/google-chrome-*`), `~/.config/dconf`, PulseAudio
  state — machine-local runtime data.
- `~/.config/opencode/service.json` — local auth/state (ignored by the
  directory's `.gitignore`).
- `~/hyprland-setup/` — build notes and recovery scripts, kept separately.

Never commit secrets. When adding a new file, check it for tokens or local
machine state first.
