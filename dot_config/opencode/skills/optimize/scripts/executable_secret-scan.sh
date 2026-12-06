#!/usr/bin/env bash
# Refuse a handoff artifact that looks like it contains a credential.
# Prints only suspicious line numbers, never the matching text.
set -uo pipefail

file=${1:-}
if [[ -z $file || ! -r $file ]]; then
  echo "usage: secret-scan.sh FILE" >&2
  exit 2
fi

pat="(sk-[A-Za-z0-9_-]{16,}|ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----|Bearer [A-Za-z0-9._-]{20,}|xox[baprs]-[A-Za-z0-9-]{10,}|(PASSWORD|SECRET|TOKEN|API_KEY)[[:space:]]*=[[:space:]]*[\"']?[A-Za-z0-9_./+-]{16,})"

if grep -nEi "$pat" "$file" >/dev/null 2>&1; then
  grep -nEi "$pat" "$file" | cut -d: -f1 | sort -un | sed 's/^/secret-scan: suspicious line /' >&2
  echo "secret-scan: possible secret; redact before reviewer/advisor handoff" >&2
  exit 1
fi
echo "secret-scan: clean"
