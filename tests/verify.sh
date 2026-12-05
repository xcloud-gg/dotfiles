#!/usr/bin/env bash
# Read-only checks for the xcloud dotfiles. Run from the repo root:
#   tests/verify.sh
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
fail=0
ok() { printf 'ok   %s\n' "$*"; }
bad() { printf 'FAIL %s\n' "$*" >&2; fail=1; }

check_file() { [[ -f $1 ]] && ok "$1" || bad "missing $1"; }

# 1. Files chezmoi owns.
for f in \
  dot_bashrc dot_gitconfig dot_config/hypr/hyprland.lua \
  dot_config/hypr/xcloud/binds.lua \
  dot_config/gtk-3.0/gtk.css dot_config/gtk-4.0/gtk.css \
  dot_config/gtk-3.0/settings.ini \
  dot_config/qt6ct/qt6ct.conf.tmpl \
  dot_config/opencode/create_private_cli.json \
  dot_local/bin/executable_xcloud-dots \
  dot_config/opencode/skills/pave/executable_pave-unlock \
  docs/HOTKEYS.md docs/THEME.md; do
  check_file "$f"
done

[[ ! -e run_once_after_configure-green-theme.sh ]] \
  && ok "no apply-time theme hook" || bad "apply-time theme hook still present"

# 2. DMS-owned files must not be managed by chezmoi (it would revert them).
if git ls-files 2>/dev/null | grep -qE '^dot_config/(hypr/dms/|dms/|kitty/dank-|gtk-[34]\.0/dank-colors\.css|qt6ct/colors/|dgop/)'; then
  bad "DMS-owned file is tracked"
else
  ok "DMS-owned files are unmanaged"
fi

# 3. JSON validity.
python3 -m json.tool dot_config/opencode/create_private_cli.json >/dev/null 2>&1 \
  && ok "json: opencode cli" || bad "invalid opencode cli.json"

# 4. Shell syntax.
for f in dot_local/bin/executable_xcloud-dots dot_config/opencode/skills/pave/executable_pave-unlock install.sh tests/verify.sh; do
  bash -n "$f" 2>/dev/null && ok "shell: $f" || bad "shell syntax: $f"
done

# 5. Green theme intent.
grep -q 'GREEN="#00FF00"' dot_local/bin/executable_xcloud-dots \
  && ok "helper seeds #00FF00" || bad "helper green seed missing"
grep -q 'SCHEME="${XCLOUD_THEME_SCHEME:-scheme-vibrant}"' dot_local/bin/executable_xcloud-dots \
  && ok "helper uses scheme-vibrant" || bad "helper scheme missing"
grep -q 'active_border = "rgb(00ff00)"' dot_config/hypr/hyprland.lua \
  && ok "literal green borders" || bad "green border override missing"
grep -q 'pcall(require, "xcloud.binds")' dot_config/hypr/hyprland.lua \
  && ok "xcloud binds loaded" || bad "xcloud binds not required"
grep -q 'SUPER + ALT + H' dot_config/hypr/xcloud/binds.lua \
  && ok "cheatsheet bind" || bad "cheatsheet bind missing"
grep -q 'SUPER + ALT + K' dot_config/hypr/xcloud/binds.lua \
  && ok "edit-bind key included" || bad "edit-bind key missing"
grep -q 'dank-colors.css' dot_config/gtk-3.0/gtk.css \
  && grep -q 'dank-colors.css' dot_config/gtk-4.0/gtk.css \
  && ok "GTK palette imported" || bad "GTK palette import missing"
grep -q 'color_scheme_path' dot_config/qt6ct/qt6ct.conf.tmpl \
  && ok "Qt palette configured" || bad "qt6ct config missing"
grep -q 'refusing $src: origin is' install.sh \
  && ok "installer checks source origin" || bad "installer trusts the source origin"
grep -q 'cannot fast-forward $src to origin/$ref' install.sh \
  && ok "installer aborts on stale source" || bad "installer ignores fast-forward failure"
grep -q 'expected $want for $ref' install.sh \
  && ok "installer verifies checked-out revision" || bad "installer does not verify revision"
run_line=$(grep -n 'systemd-run --on-active' dot_config/opencode/skills/pave/executable_pave-unlock | cut -d: -f1)
write_line=$(grep -n '> "\$FRAG"' dot_config/opencode/skills/pave/executable_pave-unlock | cut -d: -f1)
[[ -n $run_line && -n $write_line && $run_line -lt $write_line ]] \
  && ok "pave arms expiry before the grant" || bad "pave writes the grant before arming expiry"
grep -q '^\.config/hypr/dms/\*\*' .chezmoiignore \
  && ok "ignore rules use target paths" || bad "ignore rules are not target paths"

# 6. Nothing that must stay private is tracked.
if git ls-files 2>/dev/null | grep -qE 'dot_config/opencode/(service|cli)\.json$'; then
  bad "opencode auth/state file is tracked"
else
  ok "opencode auth/state not tracked"
fi

# 7. Live checks (optional).
if command -v dms >/dev/null 2>&1; then
  dms doctor >/dev/null 2>&1 && ok "dms doctor" || bad "dms doctor"
fi
if command -v hyprctl >/dev/null 2>&1 && [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
  errors=$(hyprctl configerrors 2>/dev/null)
  [[ -z $errors ]] && ok "hyprland config" || bad "hyprland config errors: $errors"
  hyprctl getoption general:col.active_border 2>/dev/null | grep -q 'ff00ff00' \
    && ok "active border ff00ff00" || bad "active border is not ff00ff00"
fi

exit "$fail"
