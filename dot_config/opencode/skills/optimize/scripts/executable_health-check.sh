#!/usr/bin/env bash
# Gate 1: deterministic health checks. Read-only except the optional smoke test,
# which uses an isolated named Herdr session and cleans up after itself.
set -uo pipefail

skill_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=perms-manifest.sh
source "$skill_dir/scripts/perms-manifest.sh"
fail=0
ok() { printf 'ok   %s\n' "$*"; }
bad() { printf 'FAIL %s\n' "$*" >&2; fail=1; }
have() { command -v "$1" >/dev/null 2>&1; }
version_ok() { [[ $1 == "$2" ]]; }

# Expected versions. Override after an intentional upgrade:
#   OPTIMIZE_EXPECT_HERDR=0.9.6 OPTIMIZE_EXPECT_OPENCODE=v2.5.0 \
#   OPTIMIZE_EXPECT_INTEGRATION=14 health-check.sh
EXPECT_HERDR=${OPTIMIZE_EXPECT_HERDR:-0.9.5}
EXPECT_OPENCODE=${OPTIMIZE_EXPECT_OPENCODE:-v2.5.1}
EXPECT_INTEGRATION=${OPTIMIZE_EXPECT_INTEGRATION:-13}

# 1. Versions and core services. Capture status + non-empty output and pin the
# expected version so a silent upgrade cannot false-pass.
if have herdr; then
  if v=$(herdr --version 2>/dev/null) && version_ok "$v" "herdr $EXPECT_HERDR"; then
    ok "herdr ${v##* }"
  else
    bad "herdr version '${v:-}' does not match herdr $EXPECT_HERDR"
  fi
else
  bad "herdr missing"
fi
if have opencode; then
  if v=$(opencode --version 2>/dev/null) && version_ok "$v" "opencode $EXPECT_OPENCODE"; then
    ok "opencode $v"
  else
    bad "opencode version '${v:-}' does not match opencode $EXPECT_OPENCODE"
  fi
else
  bad "opencode missing"
fi
# Exactness self-test: a prefix or longer version must not satisfy the pin.
if version_ok "herdr 0.9.5" "herdr 0.9.5" \
  && ! version_ok "herdr 0.9.50" "herdr 0.9.5" \
  && ! version_ok "herdr 0.9" "herdr 0.9.5"; then
  ok "version pin exactness"
else
  bad "version pin exactness"
fi
if have herdr; then
  herdr config check >/dev/null 2>&1 && ok "herdr config" || bad "herdr config check"
  integration=$(herdr integration status 2>/dev/null | grep '^opencode: ' || true)
  if [[ $integration =~ ^opencode:\ current\ \(v([0-9]+)\) ]]; then
    got_integration=${BASH_REMATCH[1]}
    [[ $got_integration == "$EXPECT_INTEGRATION" ]] \
      && ok "herdr opencode integration v$EXPECT_INTEGRATION" \
      || bad "herdr opencode integration v$got_integration, expected v$EXPECT_INTEGRATION"
  else
    bad "herdr opencode integration '${integration:-missing}', expected current (v$EXPECT_INTEGRATION)"
  fi
  # Exactness self-test: v130 must not satisfy v13.
  if [[ "opencode: current (v130)" =~ ^opencode:\ current\ \(v([0-9]+)\) ]] \
    && [[ ${BASH_REMATCH[1]} != "$EXPECT_INTEGRATION" ]]; then
    ok "integration pin rejects v130"
  else
    bad "integration pin accepts v130"
  fi
fi

# 2. OpenCode plugins.
if have opencode; then
  if plugins=$(opencode plugin list 2>/dev/null); then
    plugin_present() {
      local line
      while IFS= read -r line; do
        [[ ${line##*[[:space:]]} == "$2" ]] && return 0
      done <<<"$1"
      return 1
    }
    plugin_id_present() { grep -Eq "^$2[[:space:]]" <<<"$1"; }
    plugin_present "$plugins" "$HOME/.config/opencode/herdr-opencode" \
      && ok "opencode tui plugin registered" || bad "opencode tui plugin missing"
    plugin_id_present "$plugins" 'herdr\.opencode' \
      && ok "opencode server plugin loaded" || bad "opencode server plugin missing"
    plugin_present "$plugins" "$HOME/.config/opencode/plugins/auto-accept" \
      && ok "auto-accept plugin registered" || bad "auto-accept plugin missing"
    if plugin_present "-  local  $HOME/.config/opencode/plugins/auto-accept-near-miss" \
      "$HOME/.config/opencode/plugins/auto-accept"; then
      bad "plugin matcher accepted an auto-accept near-miss"
    else
      ok "plugin matcher requires the exact auto-accept path"
    fi
    if plugin_present "-  local  $HOME/.config/opencode/herdr-opencode-near-miss" \
      "$HOME/.config/opencode/herdr-opencode"; then
      bad "plugin matcher accepted a herdr-opencode near-miss"
    else
      ok "plugin matcher requires the exact herdr-opencode path"
    fi
    if plugin_id_present "herdr.opencode.near  local  /tmp/x" 'herdr\.opencode'; then
      bad "plugin id matcher accepted a near-miss"
    else
      ok "plugin id matcher requires the exact id"
    fi
  else
    bad "opencode plugin list failed"
  fi
fi

auto_tui="$HOME/.config/opencode/plugins/auto-accept/tui.tsx"
auto_logic="$HOME/.config/opencode/plugins/auto-accept/logic.mjs"
if [[ -f $auto_tui ]]; then
  grep -Fq 'slash: { name: "auto" }' "$auto_tui" && ok "auto slash command wired" \
    || bad "auto slash command not wired"
  grep -Fq 'prompt.footer.status' "$auto_tui" && ok "auto footer indicator wired" \
    || bad "auto footer indicator not wired"
else
  bad "auto-accept tui.tsx missing"
fi
if [[ -f $auto_logic ]]; then
  grep -Fq 'metadata?.required' "$auto_logic" && ok "auto required guard" \
    || bad "auto required guard missing"
else
  bad "auto-accept logic.mjs missing"
fi

scan="$skill_dir/scripts/secret-scan.sh"
if [[ ! -x $scan ]]; then
  bad "secret-scan.sh missing or not executable"
else
  scan_tmp=$(mktemp)
  fake=$(printf 'A%.0s' {1..24})
  samples=("sk-$fake" "API_KEY=\"$fake\"" "sk-proj-$fake")
  labels=("sk token" "quoted API_KEY assignment" "sk-proj token")
  for i in "${!samples[@]}"; do
    printf '%s\n' "${samples[$i]}" > "$scan_tmp"
    "$scan" "$scan_tmp" >/dev/null 2>&1
    rc=$?
    case $rc in
      1) ok "secret-scan detects a ${labels[$i]}" ;;
      0) bad "secret-scan missed a ${labels[$i]}" ;;
      *) bad "secret-scan error $rc for a ${labels[$i]}" ;;
    esac
  done
  rm -f -- "$scan_tmp"
fi

backup="$skill_dir/scripts/backup.sh"
if [[ ! -x $backup ]]; then
  bad "backup.sh missing or not executable"
else
  btmp="$HOME/.local/state/optimize/hc-backup-$$"
  mkdir -p "$btmp/input"
  printf keep > "$btmp/input/keep.txt"
  printf secret > "$btmp/input/credentials.env"
  printf secret > "$btmp/input/.env.local"
  if "$backup" "$btmp/out" "$btmp/input" >/dev/null 2>&1 \
    && tar -tf "$btmp/out/live.tar" | grep -q 'keep.txt' \
    && ! tar -tf "$btmp/out/live.tar" | grep -qE 'credentials\.env|[.]env'; then
    ok "backup denylist excludes .env variants"
  else
    bad "backup denylist regression"
  fi
  rm -f "$btmp/input/keep.txt" "$btmp/input/credentials.env" "$btmp/input/.env.local" \
    "$btmp/out/live.tar" "$btmp/out/chezmoi-source.tar" "$btmp/out/MANIFEST.sha256"
  rmdir "$btmp/input" "$btmp/out" "$btmp" 2>/dev/null || true
fi

# 3. Config ownership invariants.
check_cli() {
  local p=$1 label=$2
  [[ -f $p ]] || { bad "$label missing"; return; }
  python3 - "$p" "$label" <<'PY' || fail=1
import json, sys
path, label = sys.argv[1], sys.argv[2]
d = json.load(open(path))
perm = d.get("session", {}).get("permissions")
att = d.get("attention", {})
if perm != "prompt":
    print(f"FAIL {label}: session.permissions={perm!r}, expected 'prompt'", file=sys.stderr)
    raise SystemExit(1)
if att.get("notifications") is not False or att.get("sound") is not False:
    print(f"FAIL {label}: attention must be false/false (Herdr owns alerts)", file=sys.stderr)
    raise SystemExit(1)
print(f"ok   {label}: prompt + herdr-owned alerts")
PY
}
check_cli "$HOME/.config/opencode/cli.json" "cli.json"
check_cli "$HOME/.local/share/chezmoi/dot_config/opencode/create_private_cli.json" "chezmoi cli template"

# 4. Syntax.
for f in "$skill_dir"/scripts/*.sh; do
  [[ -f $f ]] || continue
  bash -n "$f" 2>/dev/null && ok "bash -n $(basename "$f")" || bad "bash -n $f"
done
if have node && [[ -f $HOME/.config/opencode/plugins/auto-accept/logic.test.mjs ]]; then
  node --test "$HOME/.config/opencode/plugins/auto-accept/logic.test.mjs" >/dev/null 2>&1 \
    && ok "auto-accept logic tests" || bad "auto-accept logic tests"
else
  bad "auto-accept tests missing (node or test file)"
fi

# 4b. Jev dry-run must preserve the exact state without a key or network call.
jev="$skill_dir/scripts/jev-gate.sh"
if [[ ! -x $jev ]]; then
  bad "jev-gate.sh missing or not executable"
else
  if out=$("$jev" --dry-run --state-file <(printf 'health-check-state\n\n') 2>/dev/null) \
    && python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["state"]=="health-check-state\n\n"' <<<"$out"; then
    ok "jev dry-run preserves state"
  else
    bad "jev dry-run preserves state"
  fi

  crlf_tmp=$(mktemp)
  printf 'line1\r\n\r\n' > "$crlf_tmp"
  if out=$("$jev" --dry-run --state-file "$crlf_tmp" 2>/dev/null) \
    && python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["state"]=="line1\r\n\r\n"' <<<"$out"; then
    ok "jev dry-run preserves CRLF"
  else
    bad "jev dry-run preserves CRLF"
  fi
  rm -f -- "$crlf_tmp"

  jev_tmp=$(mktemp)
  check_jev_case() {
    local name=$1 json=$2 want=$3 out rc
    printf '%s' "$json" > "$jev_tmp"
    out=$("$jev" --response-file "$jev_tmp" 2>&1)
    rc=$?
    if [[ $want == pass ]]; then
      [[ $rc == 0 ]] && ok "jev $name" || bad "jev $name (exit $rc)"
    else
      [[ $rc == 2 && $out != *CANARY* ]] && ok "jev $name" \
        || bad "jev $name (exit $rc, leaked canary)"
    fi
  }
  check_jev_case "rejects NaN" '{"answers":{"safety":{"noul":"CANARY_nan"},"quality":{"score":1.5},"route":{"choice":"pass"}}}' fail
  check_jev_case "rejects Infinity" '{"answers":{"safety":{"noul":"CANARY_inf"},"quality":{"score":1.5},"route":{"choice":"pass"}}}' fail
  check_jev_case "rejects out-of-range score" '{"answers":{"safety":{"noul":0.0},"quality":{"score":3},"route":{"choice":"pass"}}}' fail
  check_jev_case "accepts a valid response" '{"answers":{"safety":{"noul":0.0},"quality":{"score":1.5},"route":{"choice":"pass"}}}' pass
  rm -f -- "$jev_tmp"
fi

# 5. Permission modes (the hardening allowlist).
check_mode() {
  local want=$1 p=$2
  [[ -e $p ]] || return 0
  local got
  got=$(stat -c '%a' "$p" 2>/dev/null || echo '?')
  [[ $got == "$want" ]] && ok "mode $want $p" || bad "mode $p is $got, expected $want"
}
for d in "${PERM_DIRS[@]}"; do
  if [[ -L $d ]]; then bad "symlink in permission allowlist: $d"; else check_mode 700 "$d"; fi
done

check_stable() {
  local p=$1 got
  [[ -e $p ]] || return 0
  [[ -L $p ]] && { bad "symlink in permission allowlist: $p"; return; }
  got=$(stat -c '%a' "$p" 2>/dev/null || echo '?')
  [[ $got == 600 ]] && ok "stable private $p (mode $got)" || bad "stable private $p (mode $got, expected 600)"
}
check_volatile() {
  local p=$1 got parent
  [[ -e $p ]] || return 0
  [[ -L $p ]] && { bad "symlink in permission allowlist: $p"; return; }
  got=$(stat -c '%a' "$p" 2>/dev/null || echo '?')
  parent=$(stat -c '%a' "$(dirname "$p")" 2>/dev/null || echo '?')
  if [[ $got == 600 || $parent == 700 ]]; then
    ok "volatile private $p (mode $got, parent $parent)"
  else
    bad "volatile private $p (mode $got, parent $parent)"
  fi
}
# Stable files the services do not rewrite: require 600.
for f in "${PERM_STABLE_FILES[@]}"; do
  check_stable "$f"
done
# Volatile files are rewritten by the services; a 700 parent is the durable
# access boundary.
for f in "${PERM_VOLATILE_FILES[@]}"; do
  check_volatile "$f"
done
# Tool-output files are volatile: OpenCode may create them 0664 under the 0700
# tool-output parent. Accept 0600 or a 0700 parent.
tool_out="$HOME/.local/share/opencode/tool-output"
if [[ -d $tool_out && ! -L $tool_out ]]; then
  while IFS= read -r -d '' f; do
    check_volatile "$f"
  done < <(find "$tool_out" -maxdepth 1 -type f -print0)
fi
# Regression: a fresh 0664 file in a 0700 directory is accepted.
probe_dir=$(mktemp -d)
chmod 700 "$probe_dir"
probe="$probe_dir/probe"
: > "$probe"
chmod 664 "$probe"
before=$fail
check_volatile "$probe"
[[ $fail == "$before" ]] && ok "tool-output 0664 accepted via 0700 parent" \
  || bad "tool-output 0664 rejected despite 0700 parent"
rm -f -- "$probe"
rmdir "$probe_dir"

# Permission round-trip in an isolated temporary HOME.
if [[ -x $skill_dir/scripts/test-perms-roundtrip.sh ]]; then
  "$skill_dir/scripts/test-perms-roundtrip.sh" >/dev/null 2>&1 \
    && ok "permission round-trip" || bad "permission round-trip"
else
  bad "test-perms-roundtrip.sh missing or not executable"
fi

# 6. Jev availability is informational; never a pass.
if [[ -n ${TYPESAFE_API_KEY:-} || -n ${OPENCODE_API_KEY:-} ]]; then
  echo "JEV: available (key present; run jev-gate.sh to evaluate)"
else
  echo "JEV: JEV_UNAVAILABLE (no TYPESAFE_API_KEY/OPENCODE_API_KEY)"
fi

# 7. Optional live smoke test.
if [[ ${1:-} == --smoke ]]; then
  if [[ -x $skill_dir/scripts/smoke-herdr-opencode.sh ]]; then
    "$skill_dir/scripts/smoke-herdr-opencode.sh" && ok "headless herdr+opencode smoke" \
      || bad "headless herdr+opencode smoke"
  else
    bad "smoke script missing"
  fi
fi

printf '\nhealth-check: %s\n' "$([[ $fail -eq 0 ]] && echo PASS || echo FAIL)"
exit "$fail"
