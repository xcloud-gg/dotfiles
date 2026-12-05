#!/bin/bash
# xcloud-gg/dotfiles — one-line installer for Debian 13 and Arch.
#
#   bash <(curl -fsSL https://raw.githubusercontent.com/xcloud-gg/dotfiles/main/install.sh) [MODE] [OPTIONS]
#
# MODE (asked for when omitted on a terminal):
#   dotfiles    this repository's Hyprland/DMS dotfiles for the current user, through chezmoi (default)
#   operator    operator workstation (loki today, thor later): gh, Claude Code, ~/xcloud with xcloud-docs and
#               xcloud-state kept current (signed commits only), xcloud-approve, and an operator Claude
#               workspace that loads the current build state at every session start
#   agent-host  an xCloud agent host NOT installed from the live ISO: fetches the agent kit from a signed
#               kit-* tag of xc0-sh/xcloud-docs, verifies it against the fingerprint you type, and runs
#               bootstrap-host.sh (needs sudo)
#
# Options for every mode:  --ref REF   branch, tag or commit of this repository to use (default main).
# Pin a commit for anything that matters: …/dotfiles/<commit>/install.sh and --ref <commit>.
# Mode options:  bootstrap/<mode>.sh --help.  Everything runs from main() at the end, so a download
# cut short runs nothing.
set -euo pipefail
# Replacement refs can change object contents behind an unchanged commit ID.
export GIT_NO_REPLACE_OBJECTS=1

REPO=${XCLOUD_DOTFILES_REPO:-https://github.com/xcloud-gg/dotfiles.git}   # override only to test a fork or a local clone

usage() {  # the file may be a pipe (bash <(curl …)), so the help text is inline rather than read back
  cat <<'HELP'
usage: bash <(curl -fsSL https://raw.githubusercontent.com/xcloud-gg/dotfiles/main/install.sh) [MODE] [--ref REF] [OPTIONS]
  dotfiles     the Hyprland/DMS dotfiles for the current user (chezmoi) [default]
  operator     operator workstation: gh, Claude Code, ~/xcloud, xcloud-approve   (… operator --help)
  agent-host   agent host from a signed kit tag, then bootstrap-host.sh          (… agent-host --help)
HELP
  exit 2
}

fetch_repo() {  # DIR REF — clone this repository at REF (branch, tag or commit)
  local dir=$1 ref=$2
  if git clone -q --depth 1 --branch "$ref" "$REPO" "$dir" 2>/dev/null; then return 0; fi
  git clone -q "$REPO" "$dir" && git -C "$dir" checkout -q --detach "$ref"
}

prepare_source() {  # SRC REF — verify/update a checkout of this repository
  local src=$1 ref=$2 origin head want dirty
  if [[ -d $src/.git ]]; then
    say "updating $src"
    origin=$(git -C "$src" remote get-url origin 2>/dev/null || true)
    [[ ${origin%.git} == "${REPO%.git}" ]] \
      || die "refusing $src: origin is '${origin:-none}', expected $REPO"
    dirty=$(git -C "$src" status --porcelain --untracked-files=all --ignored) \
      || die "cannot read git status in $src"
    [[ -z $dirty ]] \
      || die "$src has local or ignored changes; commit/stash them or use a clean clone"
    if git -C "$src" ls-files -v | grep -qE '^[a-z]|^S '; then
      die "$src has assume-unchanged/skip-worktree entries; clear them first"
    fi
    # Fetch exactly the requested ref and use FETCH_HEAD: a local branch or tag
    # with the same name must never shadow what the remote publishes.
    git -C "$src" fetch -q origin "$ref" || die "ref $ref is not published in $REPO"
    want=$(git -C "$src" rev-parse "FETCH_HEAD^{commit}" 2>/dev/null) || die "cannot resolve $ref in $src"
    if git -C "$src" rev-parse --verify --quiet "refs/remotes/origin/$ref" >/dev/null; then
      if git -C "$src" show-ref --verify --quiet "refs/heads/$ref"; then
        git -C "$src" checkout -q "$ref" || die "cannot check out $ref in $src"
        git -C "$src" merge -q --ff-only "$want" || die "cannot fast-forward $src to origin/$ref"
      else
        git -C "$src" checkout -q -b "$ref" "$want" || die "cannot create $ref in $src"
      fi
    else
      git -C "$src" checkout -q --detach "$want" || die "cannot check out $want in $src"
    fi
    head=$(git -C "$src" rev-parse HEAD 2>/dev/null) || die "cannot read HEAD in $src"
    [[ $head == "$want" ]] || die "$src is at $head, expected $want for $ref"
    # HEAD already matches the published commit; make the working tree match it
    # too, then export the tree so assume-unchanged content cannot leak in.
    git -C "$src" reset -q --hard "$want" || die "cannot reset $src to $want"
    git -C "$src" clean -q -ffdx || die "cannot clean $src"
    dirty=$(git -C "$src" status --porcelain --untracked-files=all --ignored) \
      || die "cannot read git status in $src"
    [[ -z $dirty ]] || die "$src is not clean after reset"
    PREPARED_COMMIT=$want
  else
    say "cloning xcloud-gg/dotfiles@$ref into $src"
    fetch_repo "$src" "$ref" || die "cannot fetch $REPO@$ref"
    head=$(git -C "$src" rev-parse HEAD 2>/dev/null) || die "cannot read HEAD in $src"
    want=$(git -C "$src" rev-parse "$ref^{commit}" 2>/dev/null) || die "unknown ref $ref in $src"
    [[ $head == "$want" ]] || die "$src is at $head, expected $want for $ref"
    PREPARED_COMMIT=$want
  fi
}

pin_theme() {  # DIR — run the theme step from the verified checkout only
  local helper=$1/dot_local/bin/executable_xcloud-dots
  [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] || return 0
  command -v dms >/dev/null 2>&1 || return 0
  if [[ ! -x $helper ]]; then
    warn "verified revision has no xcloud-dots helper; skipping theme step"
    return 0
  fi
  "$helper" theme green
}

dotfiles_mode() {  # chezmoi + this repository for the current user
  local ref=$1 src
  [[ $EUID -ne 0 ]] || die "run the dotfiles mode as the desktop user, not root"
  pkgs git curl ca-certificates -- git curl ca-certificates
  if ! command -v chezmoi &>/dev/null; then
    if [[ $FAM == arch ]]; then pkgs -- chezmoi
    else
      say "chezmoi (upstream installer → ~/.local/bin; not packaged in trixie)"
      local ci; ci=$(mktemp)
      curl -fsSL https://get.chezmoi.io -o "$ci" \
        || curl -fsSL https://raw.githubusercontent.com/twpayne/chezmoi/master/assets/scripts/install.sh -o "$ci" \
        || die "cannot download the chezmoi installer"
      sh "$ci" -b "$HOME/.local/bin"; rm -f "$ci"
      export PATH="$HOME/.local/bin:$PATH"
      command -v chezmoi &>/dev/null || die "chezmoi did not install"
    fi
  fi
  src=$(chezmoi source-path 2>/dev/null || echo "$HOME/.local/share/chezmoi")
  prepare_source "$src" "$ref"
  local deploy_dir deployed
  deploy_dir=$(mktemp -d)
  git clone -q "$REPO" "$deploy_dir" \
    || { rm -rf "$deploy_dir"; die "cannot clone $REPO for deployment"; }
  git -C "$deploy_dir" fetch -q origin "$ref" \
    || { rm -rf "$deploy_dir"; die "ref $ref is not published in $REPO"; }
  deployed=$(git -C "$deploy_dir" rev-parse "FETCH_HEAD^{commit}" 2>/dev/null) \
    || { rm -rf "$deploy_dir"; die "cannot resolve $ref in the fresh clone"; }
  [[ $deployed == "$PREPARED_COMMIT" ]] \
    || { rm -rf "$deploy_dir"; die "fresh clone resolved $deployed, expected $PREPARED_COMMIT"; }
  git -C "$deploy_dir" checkout -q --detach "$deployed" \
    || { rm -rf "$deploy_dir"; die "cannot check out $deployed"; }
  say "chezmoi apply (verified ${deployed:0:12})"
  if ! chezmoi --source "$deploy_dir" apply; then
    rm -rf "$deploy_dir"
    die "chezmoi apply failed"
  fi
  pin_theme "$deploy_dir" || say "theme step failed; run xcloud-dots theme green"
  rm -rf "$deploy_dir"
  echo "done — log out and back in to pick up the Hyprland/DMS configuration."
  echo "theme: xcloud-dots theme green (or 'wallpaper'); hotkeys: Super+Alt+H"
}

main() {
  local mode="" ref=main args=()
  while [[ $# -gt 0 ]]; do
    case $1 in
      dotfiles|operator|agent-host) [[ -z $mode ]] || usage; mode=$1; shift ;;
      --ref) ref=${2:?--ref needs a value}; shift 2 ;;
      -h|--help) [[ -n $mode ]] && { args+=("$1"); shift; } || usage ;;
      *) args+=("$1"); shift ;;
    esac
  done
  if [[ -z $mode ]]; then
    if [[ -t 0 ]]; then
      echo "xcloud-gg/dotfiles installer — what should this machine get?"
      PS3="choose 1-3: "
      select mode in dotfiles operator agent-host; do [[ -n $mode ]] && break; done
    else mode=dotfiles; fi
  fi
  command -v git &>/dev/null || { command -v apt-get &>/dev/null && sudo apt-get install -y -q git; } || { command -v pacman &>/dev/null && sudo pacman -S --needed --noconfirm git; }
  W=$(mktemp -d); trap 'rm -rf "$W"' EXIT   # global: the trap runs after main() returns
  fetch_repo "$W/dotfiles" "$ref" || { echo "cannot fetch $REPO@$ref" >&2; exit 1; }
  # shellcheck source=bootstrap/lib.sh
  . "$W/dotfiles/bootstrap/lib.sh"
  detect_os
  echo "xcloud-gg/dotfiles@$(git -C "$W/dotfiles" rev-parse --short=12 HEAD) · mode $mode · $FAM"
  case $mode in
    dotfiles) dotfiles_mode "$ref" ;;
    operator) bash "$W/dotfiles/bootstrap/operator.sh" "${args[@]}" ;;
    agent-host)
      if [[ $EUID -eq 0 ]]; then bash "$W/dotfiles/bootstrap/agent-host.sh" "${args[@]}"
      else sudo bash "$W/dotfiles/bootstrap/agent-host.sh" "${args[@]}"; fi ;;
  esac
}

if [[ ${XCLOUD_DOTFILES_NO_MAIN:-0} != 1 ]]; then
  main "$@"
fi
