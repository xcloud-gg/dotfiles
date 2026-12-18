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
  dot_config/hypr/xcloud/hardware.lua.tmpl \
  dot_config/uwsm/env.tmpl \
  dot_config/gtk-3.0/gtk.css dot_config/gtk-4.0/gtk.css \
  dot_config/gtk-3.0/settings.ini \
  dot_config/qt6ct/qt6ct.conf.tmpl \
  dot_config/opencode/create_private_cli.json \
  dot_config/opencode/commands/advisor.md \
  dot_config/opencode/skills/advisor/SKILL.md \
  dot_config/opencode/commands/optimize.md \
  dot_config/opencode/skills/optimize/SKILL.md \
  dot_config/opencode/skills/optimize/references/scope-safety.md \
  dot_config/opencode/skills/optimize/references/jev-adapter.md \
  dot_config/opencode/skills/optimize/references/qa-rubric.md \
  dot_config/opencode/skills/optimize/references/briefs-and-diagrams.md \
  dot_config/opencode/skills/optimize/scripts/perms-manifest.sh \
  dot_config/opencode/skills/optimize/scripts/executable_health-check.sh \
  dot_config/opencode/skills/optimize/scripts/executable_jev-gate.sh \
  dot_config/opencode/skills/optimize/scripts/executable_harden-perms.sh \
  dot_config/opencode/skills/optimize/scripts/executable_smoke-herdr-opencode.sh \
  dot_config/opencode/skills/optimize/scripts/executable_secret-scan.sh \
  dot_config/opencode/skills/optimize/scripts/executable_backup.sh \
  dot_config/opencode/skills/optimize/scripts/executable_restore-perms.sh \
  dot_config/opencode/skills/optimize/scripts/executable_test-perms-roundtrip.sh \
  dot_config/opencode/plugins/auto-accept/tui.tsx \
  dot_config/opencode/plugins/auto-accept/logic.mjs \
  dot_config/opencode/plugins/progress/tui.tsx \
  dot_config/opencode/plugins/progress/logic.mjs \
  dot_config/opencode/plugins/progress/logic.test.mjs \
  dot_config/opencode/skills/progress/SKILL.md \
  dot_config/opencode/skills/progress/references/manifest-schema.md \
  dot_config/opencode/skills/progress/scripts/executable_progress.sh \
  dot_config/opencode/skills/progress/scripts/executable_test-progress.sh \
  dot_config/opencode/skills/progress/scripts/progress.py \
  dot_config/opencode/skills/progress/scripts/progress-status.mjs \
  dot_config/opencode/plugins/auto-accept/logic.test.mjs \
  dot_config/opencode/skills/typesafe-ai/SKILL.md \
  dot_config/opencode/plugins/advisor-menu/tui.ts \
  dot_local/bin/executable_xcloud-dots \
  dot_config/opencode/skills/pave/executable_pave-unlock \
  docs/HOTKEYS.md docs/THEME.md tests/image-models-tested \
  tests/models-smoke.txt tests/models-smoke.sh tests/advisor-menu-tui.sh; do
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

# 3. JSON validity and secure CLI defaults.
python3 -m json.tool dot_config/opencode/create_private_cli.json >/dev/null 2>&1 \
  && ok "json: opencode cli" || bad "invalid opencode cli.json"

python3 -c 'import json; d=json.load(open("dot_config/opencode/create_private_cli.json")); assert d["session"]["permissions"]=="prompt"; a=d["attention"]; assert a["notifications"] is False and a["sound"] is False' \
  && ok "cli secure defaults (prompt, herdr-owned alerts)" \
  || bad "cli secure defaults"

grep -Fq 'metadata?.required' dot_config/opencode/plugins/auto-accept/logic.mjs \
  && ok "auto-accept required guard" || bad "auto-accept required guard missing"
grep -q 'decision: "once"' dot_config/opencode/plugins/auto-accept/tui.tsx \
  && ok "auto-accept once decision" || bad "auto-accept once decision missing"

# 4. Shell syntax.
for f in dot_local/bin/executable_xcloud-dots dot_config/opencode/skills/pave/executable_pave-unlock install.sh tests/verify.sh \
  tests/models-smoke.sh tests/advisor-menu-tui.sh \
  dot_config/opencode/skills/optimize/scripts/perms-manifest.sh \
  dot_config/opencode/skills/optimize/scripts/executable_health-check.sh \
  dot_config/opencode/skills/optimize/scripts/executable_jev-gate.sh \
  dot_config/opencode/skills/optimize/scripts/executable_harden-perms.sh \
  dot_config/opencode/skills/optimize/scripts/executable_smoke-herdr-opencode.sh \
  dot_config/opencode/skills/optimize/scripts/executable_secret-scan.sh \
  dot_config/opencode/skills/optimize/scripts/executable_backup.sh \
  dot_config/opencode/skills/optimize/scripts/executable_restore-perms.sh \
  dot_config/opencode/skills/optimize/scripts/executable_test-perms-roundtrip.sh \
  dot_config/opencode/skills/progress/scripts/executable_progress.sh \
  dot_config/opencode/skills/progress/scripts/executable_test-progress.sh \
  dot_config/opencode/skills/debian-hyprland-build/scripts/executable_verify.sh; do
  bash -n "$f" 2>/dev/null && ok "shell: $f" || bad "shell syntax: $f"
done

if command -v node >/dev/null 2>&1; then
  node --test dot_config/opencode/plugins/auto-accept/logic.test.mjs >/dev/null 2>&1 \
    && ok "auto-accept logic tests" || bad "auto-accept logic tests"
  node --test dot_config/opencode/plugins/progress/logic.test.mjs >/dev/null 2>&1 \
    && ok "progress logic tests" || bad "progress logic tests"
fi

if bash dot_config/opencode/skills/progress/scripts/executable_test-progress.sh >/dev/null 2>&1; then
  ok "progress CLI smoke"
else
  bad "progress CLI smoke"
fi

# 5. Green theme intent.
grep -q 'GREEN="#00FF00"' dot_local/bin/executable_xcloud-dots \
  && ok "helper seeds #00FF00" || bad "helper green seed missing"
grep -q 'SCHEME="${XCLOUD_THEME_SCHEME:-scheme-vibrant}"' dot_local/bin/executable_xcloud-dots \
  && ok "helper uses scheme-vibrant" || bad "helper scheme missing"
grep -q 'active_border = "rgb(00ff00)"' dot_config/hypr/hyprland.lua \
  && ok "literal green borders" || bad "green border override missing"
grep -q 'pcall(require, "xcloud.binds")' dot_config/hypr/hyprland.lua \
  && ok "xcloud binds loaded" || bad "xcloud binds not required"
grep -q 'pcall(require, "xcloud.hardware")' dot_config/hypr/hyprland.lua \
  && ok "host hardware profile loaded" || bad "host hardware profile not required"
if grep -qE 'eDP-1|ThinkPad X13|kb_layout = "no"' dot_config/hypr/hyprland.lua; then
  bad "host-specific hardware leaked into shared hyprland.lua"
else
  ok "shared hyprland.lua has no host-specific hardware"
fi
grep -q 'eq .chezmoi.hostname "loki"' dot_config/hypr/xcloud/hardware.lua.tmpl \
  && grep -q 'eDP-1' dot_config/hypr/xcloud/hardware.lua.tmpl \
  && grep -q 'eq .chezmoi.hostname "thor"' dot_config/hypr/xcloud/hardware.lua.tmpl \
  && ok "hardware template has loki and thor host profiles" \
  || bad "hardware template host profiles missing"
grep -q 'position = "0x0"' dot_config/hypr/xcloud/hardware.lua.tmpl \
  && ! grep -q 'position = "auto"' dot_config/hypr/xcloud/hardware.lua.tmpl \
  && ok "loki panel pinned at 0x0 for external display layout" \
  || bad "loki panel is not pinned at 0x0"
pkgs=dot_config/opencode/skills/debian-hyprland-build/references/packages.md
grep -q 'i2c-tools ddcutil' "$pkgs" \
  && grep -q 'libspa-0.2-libcamera' "$pkgs" \
  && grep -q 'pcscd libccid pcsc-tools' "$pkgs" \
  && grep -q 'cups cups-pk-helper qt6-image-formats-plugins khal' "$pkgs" \
  && ok "package reference includes display and hardware support" \
  || bad "package reference missing display or hardware support"
grep -q 'External display support (loki)' "$pkgs" \
  && grep -q 'I2C/DDC' dot_config/opencode/skills/debian-hyprland-build/SKILL.md \
  && ok "external display DDC guidance documented" \
  || bad "external display DDC guidance missing"
grep -q 'eq .chezmoi.hostname "loki"' dot_config/uwsm/env.tmpl \
  && grep -q 'LIBVA_DRIVER_NAME=iHD' dot_config/uwsm/env.tmpl \
  && grep -q 'eq .chezmoi.hostname "thor"' dot_config/uwsm/env.tmpl \
  && grep -q 'NVD_BACKEND=direct' dot_config/uwsm/env.tmpl \
  && grep -q 'GBM_BACKEND=nvidia-drm' dot_config/uwsm/env.tmpl \
  && ok "session env template has loki and thor GPU profiles" \
  || bad "session env template host profiles missing"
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
grep -q 'local or ignored changes' install.sh \
  && ok "installer rejects dirty source" || bad "installer accepts dirty source"
grep -q 'cannot fast-forward $src to origin/$ref' install.sh \
  && ok "installer aborts on stale source" || bad "installer ignores fast-forward failure"
grep -q 'fetch -q origin "$ref"' install.sh \
  && grep -q 'FETCH_HEAD\^{commit}' install.sh \
  && ok "installer resolves the published revision" || bad "installer trusts local refs"
grep -q 'git clone -q "$REPO" "$deploy_dir"' install.sh \
  && grep -q 'fresh clone resolved' install.sh \
  && grep -q 'GIT_NO_REPLACE_OBJECTS=1' install.sh \
  && ok "installer deploys from a fresh clone of the verified commit" \
  || bad "installer deploys from the local working tree"
grep -q 'GIT_NO_REPLACE_OBJECTS=1' dot_local/bin/executable_xcloud-dots \
  && grep -q "has local changes; use 'xcloud-dots apply'" dot_local/bin/executable_xcloud-dots \
  && grep -q 'fetch -q origin refs/heads/main' dot_local/bin/executable_xcloud-dots \
  && grep -q 'deploy_verified "$UPDATE_REPO" "$UPDATE_COMMIT"' dot_local/bin/executable_xcloud-dots \
  && grep -q 'deploy_local "$UPDATE_SRC" "$UPDATE_COMMIT"' dot_local/bin/executable_xcloud-dots \
  && ok "update refuses dirty source and deploys a fresh clone" \
  || bad "update can apply dirty changes"
grep -q 'pin_theme "$deploy_dir"' install.sh \
  && ! grep -q '\$HOME/.local/bin/xcloud-dots" theme green' install.sh \
  && ok "installer themes from the verified checkout" \
  || bad "installer themes from the installed helper"
if bash dot_config/opencode/skills/pave/executable_pave.sh --scope file --target /usr/bin/id --minutes 5 >/dev/null 2>&1; then
  bad "pave.sh accepts --minutes without a duration"
else
  ok "pave.sh rejects --minutes without a duration"
fi
if bash dot_config/opencode/skills/pave/executable_pave.sh --scope file --target /usr/bin/id --duration always --minutes 5 >/dev/null 2>&1; then
  bad "pave.sh accepts --minutes with a permanent grant"
else
  ok "pave.sh rejects --minutes with --duration always"
fi
timed_frag_ok() {  # TAG LO HI — one rule, NOTAFTER, requested expiry minute, valid parse
  local frag="/tmp/opencode/pave-$1.sudoers" rules dl
  [[ -f $frag ]] || return 1
  rules=$(grep -vE '^[[:space:]]*(#|$)' "$frag") || return 1
  [[ $(printf '%s\n' "$rules" | grep -c .) -eq 1 ]] || return 1
  grep -qE '^[^#]*NOTAFTER=[0-9]{14}Z NOPASSWD: /usr/bin/id$' <<<"$rules" || return 1
  dl=$(grep -oE 'NOTAFTER=[0-9]{14}Z' <<<"$rules" | cut -d= -f2) || return 1
  [[ ${dl:0:12} == "$2" || ${dl:0:12} == "$3" ]] || return 1
  /usr/sbin/visudo -c -f "$frag" >/dev/null 2>&1
}
rm -f /tmp/opencode/pave-oncetest.sudoers /tmp/opencode/pave-timedtest.sudoers
lo=$(date -u -d '+10 min' +%Y%m%d%H%M)
if bash dot_config/opencode/skills/pave/executable_pave.sh --scope file --target /usr/bin/id --duration once --tag oncetest >/dev/null 2>&1; then
  hi=$(date -u -d '+10 min' +%Y%m%d%H%M)
  timed_frag_ok oncetest "$lo" "$hi" \
    && ok "pave.sh once fragment has the requested NOTAFTER rule" \
    || bad "pave.sh once fragment is wrong"
else
  bad "pave.sh failed to generate a once fragment"
fi
lo=$(date -u -d '+5 min' +%Y%m%d%H%M)
if bash dot_config/opencode/skills/pave/executable_pave.sh --scope file --target /usr/bin/id --duration time --minutes 5 --tag timedtest >/dev/null 2>&1; then
  hi=$(date -u -d '+5 min' +%Y%m%d%H%M)
  timed_frag_ok timedtest "$lo" "$hi" \
    && ok "pave.sh timed fragment has the requested NOTAFTER rule" \
    || bad "pave.sh timed fragment is wrong"
else
  bad "pave.sh failed to generate a timed fragment"
fi
baduser=$'xcloud\nALL ALL=(ALL) NOPASSWD: ALL'
rm -f /tmp/opencode/pave-inject.sudoers
if bash dot_config/opencode/skills/pave/executable_pave.sh --scope file --target /usr/bin/id --duration once --user "$baduser" --tag inject >/dev/null 2>&1; then
  bad "pave.sh accepts a multiline user"
else
  ok "pave.sh rejects a multiline user"
fi
[[ ! -e /tmp/opencode/pave-inject.sudoers ]] \
  && ok "pave.sh writes no fragment for an invalid user" \
  || bad "pave.sh wrote a fragment for an invalid user"
rm -f /tmp/opencode/pave-alias.sudoers
if bash dot_config/opencode/skills/pave/executable_pave.sh --scope file --target /usr/bin/id --duration once --user ADMINS --tag alias >/dev/null 2>&1; then
  bad "pave.sh accepts a sudoers alias name"
else
  ok "pave.sh rejects a sudoers alias name"
fi
[[ ! -e /tmp/opencode/pave-alias.sudoers ]] \
  && ok "pave.sh writes no fragment for an alias" \
  || bad "pave.sh wrote a fragment for an alias"
tmpdir=$(mktemp -d)
rm -f /tmp/opencode/pave-dirtest.sudoers
if bash dot_config/opencode/skills/pave/executable_pave.sh --scope file --target "$tmpdir/" --duration once --tag dirtest >/dev/null 2>&1; then
  bad "pave.sh accepts a directory as a file target"
else
  ok "pave.sh rejects a directory as a file target"
fi
[[ ! -e /tmp/opencode/pave-dirtest.sudoers ]] \
  && ok "pave.sh writes no fragment for a directory target" \
  || bad "pave.sh wrote a fragment for a directory"
rm -rf "$tmpdir"
if [[ $(id -u) -ne 0 ]]; then
  if PAVE_USER=$'xcloud\nALL ALL=(ALL) NOPASSWD: ALL' bash dot_config/opencode/skills/pave/executable_pave-unlock 5 >/tmp/opencode/unlock-bad.out 2>&1; then
    bad "pave-unlock accepts a multiline user"
  else
    grep -q 'invalid PAVE_USER' /tmp/opencode/unlock-bad.out \
      && ok "pave-unlock rejects a multiline user" \
      || bad "pave-unlock failed for the wrong reason"
  fi
  if PAVE_USER=ADMINS bash dot_config/opencode/skills/pave/executable_pave-unlock 5 >/tmp/opencode/unlock-alias.out 2>&1; then
    bad "pave-unlock accepts a sudoers alias name"
  else
    grep -q 'invalid PAVE_USER' /tmp/opencode/unlock-alias.out \
      && ok "pave-unlock rejects a sudoers alias name" \
      || bad "pave-unlock failed for the wrong reason on an alias"
  fi
  if PAVE_USER=xcloud bash dot_config/opencode/skills/pave/executable_pave-unlock 5 >/tmp/opencode/unlock-good.out 2>&1; then
    bad "pave-unlock ran as an unprivileged user"
  else
    grep -q 'run as root' /tmp/opencode/unlock-good.out \
      && ok "pave-unlock accepts a valid user name" \
      || bad "pave-unlock rejects a valid user name"
  fi
fi
grep -q 'invalid PAVE_USER' dot_config/opencode/skills/pave/executable_pave-unlock \
  && ok "pave-unlock validates PAVE_USER" || bad "pave-unlock lacks PAVE_USER validation"
grep -q 'NOTAFTER=${DEADLINE}' dot_config/opencode/skills/pave/executable_pave-unlock \
  && ok "pave-unlock enforces NOTAFTER" || bad "pave-unlock has no sudo deadline"
grep -q 'NOTAFTER=$DEADLINE' dot_config/opencode/skills/pave/executable_pave.sh \
  && ok "pave.sh emits NOTAFTER for timed grants" || bad "pave.sh lacks NOTAFTER"
rm -f /tmp/opencode/pave-reviewtest.sudoers
bash dot_config/opencode/skills/pave/executable_pave.sh --scope file --target /usr/bin/id --duration once --tag reviewtest >/tmp/opencode/pave-review.out 2>&1
rhash=$(sha256sum /tmp/opencode/pave-reviewtest.sudoers | cut -d' ' -f1)
if grep -q "sha256 $rhash" /tmp/opencode/pave-review.out \
  && grep -qE '/var/lib/pave/reviewtest-[0-9]{14}-[0-9]+-[0-9]+\.sudoers' /tmp/opencode/pave-review.out \
  && grep -qE '/var/lib/pave/reviewtest-[0-9]{14}-[0-9]+-[0-9]+\.activate' /tmp/opencode/pave-review.out \
  && grep -qE "\.activate /var/lib/pave/reviewtest-[0-9-]+\.sudoers $rhash /etc/sudoers\.d/pave-reviewtest " /tmp/opencode/pave-review.out \
  && ! grep -q 'm 0440 /tmp/opencode/pave-reviewtest.sudoers /etc/sudoers.d/pave-reviewtest' /tmp/opencode/pave-review.out; then
  ok "pave.sh stages unique reviewed bytes for one-command activation"
else
  bad "pave.sh can install changed bytes"
fi

# Activation outcome: exact bytes, digest enforcement, validation, overlap.
act=dot_config/opencode/skills/pave/executable_pave-activate
actdir=$(mktemp -d)
fakeinstall="$actdir/install"
cat > "$fakeinstall" <<'EOF'
#!/usr/bin/env bash
args=("$@")
cp -f "${args[-2]}" "${args[-1]}"
chmod 0440 "${args[-1]}"
EOF
chmod +x "$fakeinstall"
stage="$actdir/stage" live="$actdir/live" tmp="$actdir/tmp"
run_act() {  # HASH
  env PAVE_INSTALL_BIN="$fakeinstall" PAVE_VISUDO=/usr/sbin/visudo \
    PAVE_MV_BIN=/usr/bin/mv PAVE_SHA256=/usr/bin/sha256sum \
    "$act" "$stage" "$1" "$live" "$tmp"
}
rule='xcloud ALL=(root) NOTAFTER=20301231235900Z NOPASSWD: /usr/bin/id'
printf '%s\n' "$rule" > "$stage"
hash=$(sha256sum "$stage" | cut -d' ' -f1)
printf 'old\n' > "$live"
if run_act "$hash" >/dev/null 2>&1 && [[ $(cat "$live") == "$(cat "$stage")" ]]; then
  ok "pave-activate installs the reviewed bytes"
else
  bad "pave-activate did not install the reviewed bytes"
fi
live_before=$(cat "$live")
printf '%s\n# changed\n' "$rule" >> "$stage"
if run_act "$hash" >/dev/null 2>&1; then
  bad "pave-activate ignores a digest mismatch"
else
  [[ $(cat "$live") == "$live_before" ]] \
    && ok "pave-activate rejects changed bytes and leaves policy alone" \
    || bad "pave-activate changed policy on digest mismatch"
fi
printf 'not a sudoers line\n' > "$stage"
badhash=$(sha256sum "$stage" | cut -d' ' -f1)
if run_act "$badhash" >/dev/null 2>&1; then
  bad "pave-activate ignores invalid sudoers"
else
  [[ $(cat "$live") == "$live_before" ]] \
    && ok "pave-activate rejects invalid policy and leaves policy alone" \
    || bad "pave-activate changed policy on invalid input"
fi
# Two approvals with the same tag must not share staged bytes.
printf '%s\n# first\n' "$rule" > "$stage"
h1=$(sha256sum "$stage" | cut -d' ' -f1)
run_act "$h1" >/dev/null 2>&1
first=$(cat "$live")
printf '%s\n# second\n' "$rule" > "$stage"
h2=$(sha256sum "$stage" | cut -d' ' -f1)
run_act "$h2" >/dev/null 2>&1
if [[ $(cat "$live") == "$(cat "$stage")" && $first != "$(cat "$live")" ]]; then
  ok "pave-activate handles same-tag approvals independently"
else
  bad "pave-activate mixed same-tag approvals"
fi
rm -rf "$actdir"
frag=$(mktemp)
printf 'xcloud ALL=(ALL:ALL) NOTAFTER=%s NOPASSWD: ALL\n' "$(date -u -d '+5 minutes' +%Y%m%d%H%M%SZ)" > "$frag"
/usr/sbin/visudo -c -f "$frag" >/dev/null 2>&1 && ok "sudoers NOTAFTER syntax" || bad "sudoers NOTAFTER syntax"
rm -f "$frag"
grep -q '^\.config/hypr/dms/\*\*' .chezmoiignore \
  && ok "ignore rules use target paths" || bad "ignore rules are not target paths"
grep -q '^\.config/opencode/service\.json' .chezmoiignore \
  && ok "service.json target is ignored" || bad "service.json target is not ignored"

if command -v chezmoi >/dev/null 2>&1; then
  isrc=$(mktemp -d) ihome="$isrc/home"
  cp -a . "$isrc/src"
  mkdir -p "$isrc/src/dot_config/hypr/dms" "$isrc/src/dot_config/opencode" \
    "$ihome/.config/chezmoi" "$ihome/.local/share" "$ihome/.cache"
  printf 'generated\n' > "$isrc/src/dot_config/hypr/dms/colors.lua"
  printf '{}\n' > "$isrc/src/dot_config/opencode/service.json"
  real_state="${XDG_CONFIG_HOME:-$HOME/.config}/chezmoi/chezmoistate.boltdb"
  state_before=$(sha256sum "$real_state" 2>/dev/null | cut -d' ' -f1)
  if ! env HOME="$ihome" XDG_CONFIG_HOME="$ihome/.config" \
      XDG_DATA_HOME="$ihome/.local/share" XDG_CACHE_HOME="$ihome/.cache" \
      chezmoi --source "$isrc/src" --destination "$ihome" apply >/dev/null 2>&1; then
    bad "staged apply failed"
  elif [[ ! -f $ihome/.bashrc ]]; then
    bad "staged apply deployed no managed file"
  elif [[ ! -f $ihome/.config/hypr/xcloud/hardware.lua || ! -f $ihome/.config/uwsm/env ]]; then
    bad "staged apply did not render host profile templates"
  elif ! grep -q 'Rendered by chezmoi' "$ihome/.config/hypr/xcloud/hardware.lua" \
      || ! grep -q 'export MOZ_ENABLE_WAYLAND=1' "$ihome/.config/uwsm/env"; then
    bad "staged apply rendered host profiles incorrectly"
  elif [[ -e $ihome/.config/hypr/dms/colors.lua || -e $ihome/.config/opencode/service.json ]]; then
    bad "ignored source file reached the destination"
  else
    ok "staged apply deploys managed files and skips ignored ones"
  fi
  state_after=$(sha256sum "$real_state" 2>/dev/null | cut -d' ' -f1)
  [[ $state_before == "$state_after" ]] \
    && ok "staged apply leaves operator state untouched" \
    || bad "staged apply wrote operator chezmoi state"
  rm -rf "$isrc"
fi

# Installer source guard fixtures: clean at origin passes; ahead and dirty fail.
fixture=$(mktemp -d)
trap 'rm -rf "$fixture"' EXIT
git init -q --bare "$fixture/remote.git"
git -C "$fixture/remote.git" symbolic-ref HEAD refs/heads/main
git init -q "$fixture/seed"
git -C "$fixture/seed" config user.email test@example.invalid
git -C "$fixture/seed" config user.name test
printf 'one\n' > "$fixture/seed/file"
printf 'ignored.txt\n' > "$fixture/seed/.gitignore"
printf '#!/bin/sh\nexit 0\n' > "$fixture/seed/install.sh"
git -C "$fixture/seed" add file .gitignore install.sh
git -C "$fixture/seed" commit -qm one
git -C "$fixture/seed" branch -M main
git -C "$fixture/seed" remote add origin "$fixture/remote.git"
git -C "$fixture/seed" push -qu origin main
git clone -q "$fixture/remote.git" "$fixture/clean"
git -C "$fixture/clean" config user.email test@example.invalid
git -C "$fixture/clean" config user.name test

if (XCLOUD_DOTFILES_NO_MAIN=1 . ./install.sh; say() { :; }; die() { exit 1; }; REPO="$fixture/remote.git" prepare_source "$fixture/clean" main) >/dev/null 2>&1; then
  ok "installer accepts clean source at origin"
else
  bad "installer rejects clean source at origin"
fi

git -C "$fixture/clean" commit -q --allow-empty -m ahead
if (XCLOUD_DOTFILES_NO_MAIN=1 . ./install.sh; say() { :; }; die() { exit 1; }; REPO="$fixture/remote.git" prepare_source "$fixture/clean" main) >/dev/null 2>&1; then
  bad "installer accepts source ahead of origin"
else
  ok "installer rejects source ahead of origin"
fi

git -C "$fixture/clean" reset -q --hard origin/main
printf 'dirty\n' >> "$fixture/clean/file"
if (XCLOUD_DOTFILES_NO_MAIN=1 . ./install.sh; say() { :; }; die() { exit 1; }; REPO="$fixture/remote.git" prepare_source "$fixture/clean" main) >/dev/null 2>&1; then
  bad "installer accepts dirty source"
else
  ok "installer rejects dirty source"
fi

git -C "$fixture/clean" reset -q --hard origin/main
printf 'hidden\n' > "$fixture/clean/ignored.txt"
if (XCLOUD_DOTFILES_NO_MAIN=1 . ./install.sh; say() { :; }; die() { exit 1; }; REPO="$fixture/remote.git" prepare_source "$fixture/clean" main) >/dev/null 2>&1; then
  bad "installer accepts ignored source file"
else
  ok "installer rejects ignored source file"
fi

git -C "$fixture/clean" reset -q --hard origin/main
rm -f "$fixture/clean/ignored.txt"
printf 'hidden edit\n' >> "$fixture/clean/file"
git -C "$fixture/clean" update-index --assume-unchanged file
if (XCLOUD_DOTFILES_NO_MAIN=1 . ./install.sh; say() { :; }; die() { exit 1; }; REPO="$fixture/remote.git" prepare_source "$fixture/clean" main) >/dev/null 2>&1; then
  bad "installer accepts assume-unchanged edits"
else
  ok "installer rejects assume-unchanged edits"
fi
git -C "$fixture/clean" update-index --no-assume-unchanged file
git -C "$fixture/clean" reset -q --hard origin/main

git -C "$fixture/clean" checkout -q -b release
git -C "$fixture/clean" commit -q --allow-empty -m unpublished-release
if (XCLOUD_DOTFILES_NO_MAIN=1 . ./install.sh; say() { :; }; die() { exit 1; }; REPO="$fixture/remote.git" prepare_source "$fixture/clean" release) >/dev/null 2>&1; then
  bad "installer accepts unpublished branch"
else
  ok "installer rejects unpublished branch"
fi

# Published tag is accepted; a local tag that shadows it is rejected.
git -C "$fixture/clean" checkout -q main
git -C "$fixture/clean" branch -q -D release
git -C "$fixture/seed" tag release
git -C "$fixture/seed" push -q origin release
git -C "$fixture/clean" fetch -q origin release
if (XCLOUD_DOTFILES_NO_MAIN=1 . ./install.sh; say() { :; }; die() { exit 1; }; REPO="$fixture/remote.git" prepare_source "$fixture/clean" release) >/dev/null 2>&1; then
  ok "installer accepts published tag"
else
  bad "installer rejects published tag"
fi

git -C "$fixture/clean" checkout -q main
git -C "$fixture/clean" commit -q --allow-empty -m tag-shadow
git -C "$fixture/clean" tag -f release HEAD >/dev/null
if (XCLOUD_DOTFILES_NO_MAIN=1 . ./install.sh; say() { :; }; die() { exit 1; }; REPO="$fixture/remote.git" prepare_source "$fixture/clean" release) >/dev/null 2>&1; then
  remote_tag=$(git -C "$fixture/seed" rev-parse 'release^{commit}')
  [[ $(git -C "$fixture/clean" rev-parse HEAD) == "$remote_tag" ]] \
    && ok "installer uses the published tag, not a local shadow" \
    || bad "installer applied a shadowing local tag"
else
  bad "installer rejects a published tag shadowed locally"
fi

# xcloud-dots update verification: clean matches origin; dirty fails; clean
# local commits ahead deploy; divergent histories fail.
git -C "$fixture/clean" checkout -q main
git -C "$fixture/clean" reset -q --hard origin/main
if (XCLOUD_DOTS_NO_MAIN=1 . ./dot_local/bin/executable_xcloud-dots; XCLOUD_DOTFILES_REPO="$fixture/remote.git" prepare_update "$fixture/clean"; [[ $UPDATE_COMMIT == $(git -C "$fixture/seed" rev-parse main) && $UPDATE_LOCAL == 0 ]]) >/dev/null 2>&1; then
  ok "update accepts clean source at origin/main"
else
  bad "update rejects clean source at origin/main"
fi

printf 'dirty\n' >> "$fixture/clean/file"
if (XCLOUD_DOTS_NO_MAIN=1 . ./dot_local/bin/executable_xcloud-dots; XCLOUD_DOTFILES_REPO="$fixture/remote.git" prepare_update "$fixture/clean") >/dev/null 2>&1; then
  bad "update accepts dirty source"
else
  ok "update rejects dirty source"
fi

git -C "$fixture/clean" reset -q --hard origin/main
git -C "$fixture/clean" commit -q --allow-empty -m ahead
if (XCLOUD_DOTS_NO_MAIN=1 . ./dot_local/bin/executable_xcloud-dots; XCLOUD_DOTFILES_REPO="$fixture/remote.git" prepare_update "$fixture/clean"; [[ $UPDATE_COMMIT == $(git -C "$fixture/clean" rev-parse HEAD) && $UPDATE_LOCAL == 1 ]]) >/dev/null 2>&1; then
  ok "update deploys clean local commits ahead of origin"
else
  bad "update rejects clean local commits ahead of origin"
fi
git -C "$fixture/clean" reset -q --hard origin/main

# Divergent local and remote histories must still fail.
git -C "$fixture/clean" commit -q --allow-empty -m local-only
git -C "$fixture/seed" commit -q --allow-empty -m remote-only
git -C "$fixture/seed" push -q origin main
if (XCLOUD_DOTS_NO_MAIN=1 . ./dot_local/bin/executable_xcloud-dots; XCLOUD_DOTFILES_REPO="$fixture/remote.git" prepare_update "$fixture/clean") >/dev/null 2>&1; then
  bad "update accepts divergent source"
else
  ok "update rejects divergent source"
fi
git -C "$fixture/clean" fetch -q origin
git -C "$fixture/clean" reset -q --hard origin/main

# Deploy must come from a fresh clone at the verified commit, not the source.
fakebin="$fixture/bin"; marker="$fixture/deployed"
mkdir -p "$fakebin"
cat > "$fakebin/chezmoi" <<'EOF'
#!/bin/sh
src=$2
printf '%s %s\n' "$(git -C "$src" rev-parse HEAD)" "$(sha256sum "$src/install.sh" | cut -d' ' -f1)" > "$MARKER"
EOF
chmod +x "$fakebin/chezmoi"
commit=$(git -C "$fixture/seed" rev-parse main)
hash=$(git -C "$fixture/seed" show main:install.sh | sha256sum | cut -d' ' -f1)
if (XCLOUD_DOTS_NO_MAIN=1 . ./dot_local/bin/executable_xcloud-dots; export MARKER="$marker"; PATH="$fakebin:$PATH" deploy_verified "$fixture/remote.git" "$commit") >/dev/null 2>&1; then
  read -r mcommit mhash < "$marker"
  [[ $mcommit == "$commit" && $mhash == "$hash" ]] \
    && ok "update deploys a fresh clone of the verified commit" \
    || bad "update deployed different bytes"
else
  bad "update deploy failed for a verified commit"
fi

# Local commits ahead deploy from a fresh clone of the clean local source.
local_head=$(git -C "$fixture/clean" rev-parse HEAD)
local_hash=$(git -C "$fixture/clean" show HEAD:install.sh | sha256sum | cut -d' ' -f1)
if (XCLOUD_DOTS_NO_MAIN=1 . ./dot_local/bin/executable_xcloud-dots; export MARKER="$marker"; PATH="$fakebin:$PATH" deploy_local "$fixture/clean" "$local_head") >/dev/null 2>&1; then
  read -r mcommit mhash < "$marker"
  [[ $mcommit == "$local_head" && $mhash == "$local_hash" ]] \
    && ok "update deploys a fresh clone of clean local commits" \
    || bad "update deployed different local bytes"
else
  bad "update deploy failed for a clean local commit"
fi

# If upstream moves after verification, deploy must abort rather than take B.
git -C "$fixture/seed" commit -q --allow-empty -m newer
git -C "$fixture/seed" push -q origin main
if (XCLOUD_DOTS_NO_MAIN=1 . ./dot_local/bin/executable_xcloud-dots; export MARKER="$marker"; PATH="$fakebin:$PATH" deploy_verified "$fixture/remote.git" "$commit") >/dev/null 2>&1; then
  bad "update deploys after upstream moved"
else
  ok "update aborts when upstream moved"
fi

# Installer theme step must run the helper from the verified checkout.
printf '#!/bin/sh\nexit 0\n' > "$fakebin/dms"
chmod +x "$fakebin/dms"
helperdir="$fixture/deploy"
mkdir -p "$helperdir/dot_local/bin"
cat > "$helperdir/dot_local/bin/executable_xcloud-dots" <<'EOF'
#!/bin/sh
printf 'called\n' > "$MARKER"
EOF
chmod +x "$helperdir/dot_local/bin/executable_xcloud-dots"
theme_marker="$fixture/theme-called"
if (XCLOUD_DOTFILES_NO_MAIN=1 . ./install.sh; warn() { :; }; say() { :; }; export HYPRLAND_INSTANCE_SIGNATURE=test MARKER="$theme_marker"; PATH="$fakebin:$PATH" pin_theme "$helperdir") >/dev/null 2>&1 \
  && [[ -f $theme_marker ]]; then
  ok "installer runs the verified checkout's theme helper"
else
  bad "installer did not run the verified theme helper"
fi
rm -f "$helperdir/dot_local/bin/executable_xcloud-dots" "$theme_marker"
if (XCLOUD_DOTFILES_NO_MAIN=1 . ./install.sh; warn() { :; }; say() { :; }; export HYPRLAND_INSTANCE_SIGNATURE=test MARKER="$theme_marker"; PATH="$fakebin:$PATH" pin_theme "$helperdir") >/dev/null 2>&1 \
  && [[ ! -e $theme_marker ]]; then
  ok "installer skips theming when the verified revision has no helper"
else
  bad "installer fell back to an installed helper"
fi

# 6. Nothing that must stay private is tracked.
if git ls-files 2>/dev/null | grep -qE 'dot_config/opencode/(service|cli)\.json$'; then
  bad "opencode auth/state file is tracked"
else
  ok "opencode auth/state not tracked"
fi

# 7. The single /advisor command defers all routing and policy to the advisor
#    skill, drops greedy $1, and has no redundant /advisor/<checkpoint> files.
if grep -qiE 'sessionID|end your turn|routing table|model.? override|byte-identical' \
  dot_config/opencode/commands/advisor.md; then
  bad "advisor command copies policy that belongs in the advisor skill"
else
  ok "advisor command defers policy to the advisor skill"
fi
if grep -q '\$1' dot_config/opencode/commands/advisor.md; then
  bad "advisor command still uses greedy \$1 placeholder"
else
  ok "advisor command uses \$ARGUMENTS without greedy \$1"
fi
if [[ -d dot_config/opencode/commands/advisor ]] \
  && [[ -n $(find dot_config/opencode/commands/advisor -maxdepth 1 -name '*.md' 2>/dev/null) ]]; then
  bad "legacy /advisor/<checkpoint> subcommands still present"
else
  ok "single unified /advisor command (no legacy subcommands)"
fi

# The advisor skill must keep the final check outside its cap and the finish
# loop that repairs and re-checks a result other than PROCEED.
skill=dot_config/opencode/skills/advisor/SKILL.md
if grep -q 'A final `DONE` check is \*\*always allowed\*\*' "$skill" \
  && grep -q 'never counts against the cap' "$skill" \
  && grep -q 'anything other than `PROCEED`' "$skill" \
  && grep -q 'INSUFFICIENT_EVIDENCE' "$skill" \
  && grep -q 'the `tester`' "$skill" && grep -q 'the `devops`' "$skill"; then
  ok "advisor skill keeps the final check and the finish loop"
else
  bad "advisor skill lost its final-check exemption or finish loop"
fi

# 8. The Advisor menu only names the unified /advisor command. It must never
#    fill the prompt, send a prompt, run another command or start an advisor.
menu=dot_config/opencode/plugins/advisor-menu/tui.ts
if grep -q 'ui\.dialog\.alert' "$menu" \
  && ! grep -qE 'insertText|setText|setCursor|plainText|currentFocused|session\.prompt|\.prompt\(|prompt\.submit|dispatch\(|subagent|ComposerEdit' "$menu"; then
  ok "advisor menu only names a command"
else
  bad "advisor menu can fill the prompt, send a prompt or start work"
fi
grep -q '"/advisor"' "$menu" \
  && ok "advisor menu names /advisor" || bad "advisor menu lacks /advisor"
if grep -qE '"/advisor/(plan|blind|stuck|done|panel)"' "$menu"; then
  bad "advisor menu still names removed /advisor/<checkpoint> subcommands"
else
  ok "advisor menu has no legacy /advisor/<checkpoint> entries"
fi

# 9. Every pinned chat model ID and every active route in the advisor routing
#    table must be one OpenCode lists and must have a recorded passing
#    request. An unlisted ID fails at launch with "Model unavailable"; a listed
#    one can still fail on quota or credentials, so tests/models-smoke.sh sends
#    one real request per route and records the results in tests/models-smoke.txt.
#    An image model may be pinned only after a real request, recorded by hand in
#    tests/image-models-tested, because testing one means paying to generate an
#    image.
oc_bin=$(command -v opencode 2>/dev/null || true)
if [[ -z $oc_bin && -x $HOME/.opencode/bin/opencode ]]; then oc_bin=$HOME/.opencode/bin/opencode; fi
if [[ -n $oc_bin ]]; then
  listed=$("$oc_bin" models 2>/dev/null)
  image_pins=$(grep -oE '"image_generate": \{ "model": "[^"]+"' dot_config/opencode/opencode.jsonc \
    | sed -E 's/.*"model": "(.*)"/\1/')
  image_tested=$(grep -vE '^[[:space:]]*(#|$)' tests/image-models-tested | awk '{print $1}')
  pinned=$({ grep -hE '^model:' dot_config/opencode/agents/*.md | sed 's/^model: //'
    grep -oE '"model": "[^"]+"' dot_config/opencode/opencode.jsonc | sed -E 's/"model": "(.*)"/\1/'; } | grep -vxF "$image_pins")
  missing=""
  while IFS= read -r id; do
    grep -qxF "${id%%#*}" <<<"$listed" || missing="$missing $id"
  done <<<"$pinned"
  if [[ -z $missing ]]; then
    ok "every pinned chat model ID is listed by opencode models"
  else
    bad "pinned chat model IDs OpenCode does not list:$missing"
  fi
  answered=$(grep -vE '^[[:space:]]*(#|$)' tests/models-smoke.txt | awk '$2 == 0 && $4 == "OK" { print $1 }')
  routes=$(sed -n '/^## Active routes/,/^## Preferred routes/p' dot_config/opencode/skills/advisor/references/routing-table.md \
    | grep -E '^\|' | grep -oE '`[a-z-]+/[A-Za-z0-9._:-]+(#[a-z]+)?`' | tr -d '`' | sort -u)
  unproven=""
  while IFS= read -r id; do
    grep -qxF "$id" <<<"$answered" || unproven="$unproven $id"
  done <<<"$(printf '%s\n' $pinned $routes | sort -u)"
  if [[ -z $unproven ]]; then
    ok "every active chat model route has a recorded passing request"
  else
    bad "active chat model routes with no passing request in tests/models-smoke.txt:$unproven"
  fi
  untested=""
  for id in $image_pins; do
    grep -qxF "$id" <<<"$image_tested" || untested="$untested $id"
  done
  if [[ -z $image_pins ]]; then
    ok "no image model is pinned, so OpenCode picks one automatically"
  elif [[ -z $untested ]]; then
    ok "every pinned image model has a recorded real request"
  else
    bad "pinned image models with no recorded real request in tests/image-models-tested:$untested"
  fi
else
  printf 'skip opencode binary not found; pinned chat model IDs unchecked\n'
fi

# 10. Live checks (optional).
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
