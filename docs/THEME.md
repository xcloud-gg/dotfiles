# Theme

The desktop is tinted from a single seed color. DMS runs Matugen and writes the
palette into Hyprland, kitty, GTK 3/4, Qt 6, dgop, Firefox and the DMS shell.

## Green

`xcloud-dots theme green` pins the seed to `#00FF00`:

- `currentThemeName` → `dynamic` (DMS's Matugen theme)
- `matugenSeedColor` → `#00FF00`
- `matugenScheme` → `scheme-vibrant`
- `matugenSpec` → `2025`

The seed wins over the wallpaper, so changing the wallpaper keeps the green
tint. Window borders are also forced to literal `#00FF00` / `#006600` at the end
of `hyprland.lua`, after the DMS color module and the host `xcloud.hardware`
require, so they stay pure green.

## Other modes

```sh
xcloud-dots theme wallpaper      # clear the seed, follow the wallpaper
xcloud-dots theme '#22CC88'      # any other seed
xcloud-dots theme status         # settings + current accent
```

The settings live in `~/.config/dms/settings.json`. DMS watches that file and
regenerates on save. `xcloud-dots theme ...` merges the green keys into it;
`install.sh dotfiles` runs that step automatically when a live DMS session is
detected, and a bare `chezmoi init --apply` or headless install runs it after
login.

## Generated vs managed

| Owner | Files |
|---|---|
| DMS/Matugen | `~/.config/hypr/dms/*.lua`, `kitty/dank-*.conf`, `gtk-*/dank-colors.css`, `qt6ct/colors/matugen.conf`, `dgop/colors.json`, `dms/firefox.css`, `dms/settings.json` |
| chezmoi | `hyprland.lua`, `hypr/xcloud/{binds,hardware}.lua`, `kitty.conf`, `uwsm/env`, `xcloud-dots` |

DMS-owned files are not managed by chezmoi, so `dms setup`, the keybind editor,
wallpaper changes and Matugen regenerations are never reverted by an apply. Do
not hand-edit generated colors; change the seed or the wallpaper instead.

Applications pick the palette up through the managed wiring: GTK 3/4 read
`gtk.css`, which imports `dank-colors.css` and applies its surfaces to
`window`, `headerbar` and view widgets; Qt apps read `qt6ct.conf` because
`uwsm/env` (rendered from `env.tmpl` per host) sets `QT_QPA_PLATFORMTHEME=qt6ct` and `QT_STYLE_OVERRIDE=Fusion`.
Restart an already-running GTK/Qt app after changing the theme.

`~/Pictures/Wallpapers` is the wallpaper source. OpenCode's TUI uses the
built-in `matrix` theme (green) from `cli.json`; it does not read the DMS palette.
