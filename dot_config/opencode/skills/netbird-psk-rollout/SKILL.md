---
name: NetBird PSK Rollout
description: Use when gating, staging, rolling out, verifying, or rolling back a WireGuard pre-shared key (PSK) across all NetBird mesh peers — Phase 0 live-inventory and policy proof, phone/live-ISO capability gates, staging-pair handshake/mismatch/removal tests, simultaneous cutover with dead-man rollback, and honest gate-result recording. Never apply a PSK to a live peer before the gates pass.
---

# NetBird PSK Rollout

Canonical design for the xCloud mesh (100.69.69.0/24):
`<XCLOUD_DIR>/netbird-psk-rollout-plan.md` (on loki `<XCLOUD_DIR>` =
`~/xCloud`) — read it first; this skill is
the executable gate workflow. Gate checklist with dated evidence:
[references/gates.md](references/gates.md).

## When to use

Any request to enable, stage, rotate, verify, or remove a WireGuard PSK on
NetBird peers, or to answer "can we do the PSK rollout yet?".

## Non-negotiables

- A static PSK has **no permissive mode**: peers with and without it never
  connect. Partial rollout = partitioned mesh. All-or-nothing inside one window.
- **Never** enroll staging peers on the live account before the live policy
  export proves there is no default allow-all policy. Design intent
  (`<XCLOUD_DIR>/aiOS-master-design.md:70` — "remove the permissive default
  full-mesh policy") is not live proof.
- **Never** test apply/remove on a production/roaming peer's real profile
  (e.g. `loki`) — staging uses disposable peers only.
- **Never** bake the PSK into the fenrir live ISO, git, chat, shell history,
  or logs. Record only its SHA-256 fingerprint.
- **Never** change Rosenpass, policies, or routes in the same window as a PSK
  cutover — one variable at a time.
- Cutover control path must be secnet/console, never mesh SSH alone.
- A Setup Key is enrollment-only; revoking it never disconnects a peer. The
  PSK gates the data plane. Both mechanisms stay in use and are not interchangeable.

## Workflow

### 0. Live proof (read-only; stop here if access is unproven)

`NB_API` is the NetBird management API base URL (operator-supplied per run;
never stored in this skill). Fail fast when it or the PAT is unset — without
echoing values:

```bash
: "${NB_API:?NB_API unset}"; : "${NETBIRD_PAT:?NETBIRD_PAT unset}"
```

```bash
curl -s -H "Authorization: Token $NETBIRD_PAT" -H 'Accept: application/json' \
  "$NB_API/api/peers"    | jq '[.[] | {name, os, connected, last_seen}]'
curl -s -H "Authorization: Token $NETBIRD_PAT" -H 'Accept: application/json' \
  "$NB_API/api/policies" | jq '.policies[] | {name, enabled, rules}'
```

Diff the live peer list against plan §2 (xcloud.yaml mesh entries). Classify
every live peer (platform, admin path, out-of-band access); unclassified = stop.
Prove out-of-band per peer over secnet (`10.13.37.x`) or PVE console.

### 1. Capability gates

- **G1 phones — BLOCKED:** iOS accepts `preSharedKey` only via Managed App Configuration
  (lands when the app is open, ~30 s; background/VPN-on-demand may run the last
  seen policy; tvOS excluded). Android/Linux have **no MDM channel** in NetBird
  docs. No MDM in xCloud today → phones are **BLOCKED** until live OS inventory +
  platform decision exist (see references/gates.md). Never silently exclude
  phones (`mobile → proxy`).
- **G2 fenrir (live ISO):** operator chooses per-boot PSK entry or encrypted
  persistence. Baking into the image = leak. OPEN until decided.
- **G3 removal:** proven in Phase 2 per platform before any production change.

### 2. Staging proof (disposable pair only)

Operator creates: scratch group with **zero** policies/routes to production
groups + one-off short-expiry setup key confined to that group. Two disposable
PVE LXCs over secnet (never the operator's roaming workstation). Prove in order:
baseline connect → PSK on one side only **fails** handshake → same PSK both
sides connects and survives service restart/reboot → mismatched PSKs fail →
removal restores baseline. Record fingerprints only. Then delete staging peers,
key, and group; verify the live peer list is unchanged.

Apply (Linux, primary path — to be proven in Phase 2). Stop the service, edit
the config atomically through a same-directory temp file, validate the JSON,
then start:

```bash
systemctl stop netbird
jq --rawfile psk /root/netbird-psk/psk \
  '.PreSharedKey = ($psk | rtrimstr("\n"))' \
  /var/lib/netbird/default.json > /var/lib/netbird/default.json.new
jq -e . /var/lib/netbird/default.json.new >/dev/null   # must parse
mv /var/lib/netbird/default.json.new /var/lib/netbird/default.json
chmod 600 /var/lib/netbird/default.json
systemctl start netbird
```

Do **not** pass the PSK as `--preshared-key` argv (`netbird up --preshared-key "$(cat …)"`):
the value is readable via `/proc/<pid>/cmdline` by local users while the CLI
runs. No `NB_*PRESHARED*` environment-variable name exists in the client 0.84.1
binary (checked via `strings` on 2026-12-07; re-check this claim on every
client upgrade), so there is no env-var form to fall back on.
Rollback candidates to prove in staging — Windows:
`reg delete "HKLM\Software\Policies\NetBird" /v PreSharedKey /f`;
Linux: stop service → the same atomic jq edit with `del(.PreSharedKey)` →
validate → start service (last resort: delete profile and re-login). Some GUIs
cannot clear a set PSK — assume broken until proven otherwise.

### 3. Generate + vault (only after Phase 2 passes)

```bash
umask 077; wg genpsk > /root/netbird-psk/psk   # never print it
tr -d '\n' < /root/netbird-psk/psk | sha256sum   # stdin hash; record fingerprint only
```

Vault metadata records the **full** SHA-256; the plan execution log (§12)
displays the first 16 hex chars of the same hash. Verification always
compares the **full** hash, never the truncated display. Store the PSK in SOPS+age /
OpenBao KV, `0600`, `no_log: true` in transit.

### 4. Cutover (≤15 min window, timers, dead-man)

Pre-stage inactive PSK + activation/rollback scripts on **every** peer;
verify each copy's fingerprint by comparing **full** SHA-256 hashes (the
first-16-hex log display is not the comparison value). Arm per-host T0 timers (stagger ≤30 s) and a
T0+15 min dead-man rollback that fires unless the post-check marker exists
(service active + management connected + handshake <2 min via
`wg show wt0 latest-handshakes` + ping to the routing peer). Any dead-man
firing = roll **all** peers back and abort; a partial rollback partitions
exactly like a partial rollout.

### 5. Verify + steady state

Per peer: connected peers (force traffic — lazy connection shows 0/0 idle),
fresh handshakes on core peers, ping matrix for policy-allowed pairs, routing
via sleipnir-hq, negative test with a sacrificial no-PSK peer (must fail,
then deleted), reboot persistence on one non-critical peer, logs contain no
PSK. Afterwards: every new peer gets the PSK before first `netbird up`;
alert on management-connected-but-zero-handshakes; rotation = repeat §3–5.

## Anti-patterns

- Passing the PSK via `--preshared-key` argv — readable in `/proc/<pid>/cmdline`
  by local users while the CLI runs; use the service-stopped config edit.
- Testing on a live peer "just to see if it takes" — proves partition, not rollout.
- Treating a docs page or design doc as live-state proof.
- Enrolling staging peers before the policy export (default allow-all risk).
- Calling a blocked gate "passed" because the tooling gap is inconvenient.
- Printing the PSK "to confirm" — fingerprint equality is the confirmation.

## Verify and report

Report each gate as PASS / BLOCKED / OPEN with the verbatim evidence (command,
exit code, tail), severity-ordered (blocker, major, minor, nit). Update the
plan doc execution log (§12/§13) and `references/gates.md` in the same change.
A gate that could not be run is BLOCKED with its exact prerequisite named —
never upgraded by assumption.
