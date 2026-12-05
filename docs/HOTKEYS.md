# Hotkeys

DMS owns the default bind set. The xcloud additions live in
`~/.config/hypr/xcloud/binds.lua`, loaded before `binds-user.lua`; personal
overrides live in `~/.config/hypr/dms/binds-user.lua`, which the DMS keybind
editor rewrites.

## Change a hotkey

| Method | Use |
|---|---|
| `Super + ,` → Keybinds | DMS editor; writes `binds-user.lua` and keeps only bind lines |
| `dms keybinds set hyprland "SUPER + ALT + H" 'hl.dsp.exec_cmd("...")' --desc "<label>"` | One-off override from a terminal |
| `dms keybinds show hyprland` | Print the effective cheatsheet |
| `xcloud-dots edit` | Open `binds-user.lua` in `$EDITOR` |
| `Super + Alt + K` | Same, in kitty + nvim |
| `Super + Alt + H` | Toggle the on-screen cheatsheet (layout-independent) |
| `xcloud-dots hotkeys` | Print the cheatsheet |

After editing Lua, `hyprctl reload`; `hyprctl configerrors` must stay empty.
`Super + Shift + /` is DMS's stock cheatsheet bind, but `Slash` needs Shift on
some layouts (including `no`), so `Super + Alt + H` is the reliable path.

## xcloud binds

| Keys | Action |
|---|---|
| `Super + Alt + H` | Keybind cheatsheet overlay |
| `Super + Alt + K` | Edit `binds-user.lua` in kitty + nvim |

## Useful defaults

| Keys | Action |
|---|---|
| `Super + Return` / `Super + T` | kitty |
| `Super + Space` | DMS spotlight |
| `Super + V` | clipboard history |
| `Super + A` | control center |
| `Super + Y` | wallpaper picker |
| `Super + X` | power menu |
| `Super + Alt + L` | lock |
| `Super + Tab` | window overview |
| `Print` / `Ctrl + Print` / `Alt + Print` | region / full / window screenshot |
| `Super + Shift + C` | color picker |
| `Super + Alt + N` | night light |

The full list is `dms keybinds show hyprland`.
