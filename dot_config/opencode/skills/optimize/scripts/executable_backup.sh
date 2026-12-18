#!/usr/bin/env bash
# Path-preserving backup for @optimize. Usage:
#   backup.sh [OUT_DIR] [PATH...]
# Expands directories to files, refuses the secret denylist, archives paths
# relative to $HOME, archives only the corresponding chezmoi source files, and
# writes a recursive sha256 manifest.
set -euo pipefail

usage() {
  cat <<'EOF'
usage: backup.sh [OUT_DIR] [PATH...]
Defaults: OUT_DIR=~/.local/state/optimize/backup-<timestamp>;
          PATH=the default allowlist.
Restore: tar -C "$HOME" -xpf OUT_DIR/live.tar
         tar -C ~/.local/share/chezmoi -xpf OUT_DIR/chezmoi-source.tar
         (cd OUT_DIR && sha256sum -c MANIFEST.sha256)
EOF
}

if [[ ${1:-} == -h || ${1:-} == --help ]]; then usage; exit 0; fi

out=${1:-$HOME/.local/state/optimize/backup-$(date +%Y%m%dT%H%M%S)}
if (($#)); then shift; fi

paths=("$@")
if ((${#paths[@]} == 0)); then
  paths=(
    "$HOME/.config/opencode"
    "$HOME/.config/herdr"
    "$HOME/.config/kitty/kitty.conf"
    "$HOME/.config/hypr/xcloud"
    "$HOME/.config/hypr/dms/binds-user.lua"
    "$HOME/.bashrc"
    "$HOME/.profile"
    "$HOME/.config/environment.d"
    "$HOME/docs"
  )
fi

# Anything matching this is never copied, even inside an allowed directory.
deny_re='(^|/)(service\.json|[^/]*\.env(\.[^/]*)?|\.ssh(/|$)|gh(/|$)|netbird(/|$)|NetBird(/|$)|google-chrome[^/]*(/|$)|opencode\.db.*|opencode\.log|prompt-history\.jsonl|frecency\.jsonl|tool-output(/|$)|sessions(/|$)|session\.json$|dms/[^/]*\.lua$)'

files=()
for p in "${paths[@]}"; do
  if [[ -L $p ]]; then
    echo "backup: skip symlink $p" >&2
    continue
  elif [[ -d $p ]]; then
    while IFS= read -r -d '' f; do files+=("$f"); done < <(find "$p" -type f -print0)
  elif [[ -f $p ]]; then
    files+=("$p")
  else
    echo "backup: skip missing $p" >&2
  fi
done

rels=()
srcs=()
for f in "${files[@]}"; do
  case $f in
    "$HOME"/*) rel=${f#"$HOME"/} ;;
    *) echo "backup: skip outside HOME $f" >&2; continue ;;
  esac
  if [[ $f != "$HOME/.config/hypr/dms/binds-user.lua" && $rel =~ $deny_re ]]; then
    echo "backup: skip denied $rel" >&2
    continue
  fi
  rels+=("$rel")
  if src=$(chezmoi source-path "$f" 2>/dev/null); then
    case $src in
      "$HOME/.local/share/chezmoi"/*) srcs+=("${src#"$HOME/.local/share/chezmoi"/}") ;;
    esac
  fi
done

if ((${#rels[@]} == 0)); then
  echo "backup: no files to archive" >&2
  exit 2
fi

install -d -m700 "$out"
tar -C "$HOME" -cpf "$out/live.tar" "${rels[@]}"
if ((${#srcs[@]})); then
  mapfile -t srcs < <(printf '%s\n' "${srcs[@]}" | sort -u)
  tar -C "$HOME/.local/share/chezmoi" -cpf "$out/chezmoi-source.tar" "${srcs[@]}"
fi
(
  cd "$out"
  find . -type f ! -name MANIFEST.sha256 -print0 | sort -z | xargs -0 sha256sum > MANIFEST.sha256
)
echo "backup: $out"
echo "restore: tar -C \"$HOME\" -xpf \"$out/live.tar\""
