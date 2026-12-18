# Gate evidence — NetBird PSK rollout

Dated results for `<XCLOUD_DIR>/netbird-psk-rollout-plan.md`.
Update this file (and plan §13) in the same change as any gate re-run.

## 2026-12-07 — Phase 0/2 attempt (advisor PLAN: ADJUST, hybrid D)

Advisor verdict (Tinsel Alpha, PLAN checkpoint): adopt hybrid D — read-only
Phase 0 reconciliation first, staging enrollment only with proven live-policy
isolation, otherwise stop at Option C; reject testing on `loki`'s profile.
Adopted in full; the PVE-LXC staging pattern was noted, but live policy proof
still gates any enrollment.

| Gate | Result | Evidence |
|---|---|---|
| Live peer/policy export (Phase 0.1) | **BLOCKED** | `netbird status` on loki: Management+Signal Connected, Peers `0/0` even after pinging 100.69.69.5/.9/.10/.16/.101 (all NO-REPLY). `curl -sI https://netbird.xcloud.gg/` → `000`, 20 s timeout, exit 28; `dashboard.xcloud.gg` identical. No `NETBIRD_*` env vars on loki; API needs `Authorization: Token <PAT>`. Prerequisite: operator PAT (dashboard) or restored dashboard reachability, then GET `/api/peers` + `/api/policies`. |
| Out-of-band paths (Phase 0.5) | **BLOCKED** (sub-evidence: secnet path proven; per-peer console paths unproven) | From loki: secnet route via `wlp0s20f3` (src 10.13.37.100); asgard 10.13.37.30 ping OK, `https://10.13.37.30:8006` → 200. Per-peer console paths are design-level only, unproven live. |
| G1 phones | **BLOCKED** | NetBird docs: iOS `preSharedKey` via Managed App Configuration only (applies app-open/~30 s; background/VPN-on-demand runs last-seen policy; tvOS tunnel excluded). "Linux and Android have no MDM channel today." xCloud has no MDM. Prerequisite: live OS inventory from the peer export + explicit platform decision (MDM adoption vs phones-leave-mesh vs abort). |
| G2 fenrir live ISO | **OPEN** | Operator decision pending: per-boot PSK entry vs encrypted persistence. Baking the PSK into the ISO is forbidden. |
| G3 removal + Phase 2 staging | **BLOCKED** (not failed) | Prerequisites: (1) live policy export proving no default allow-all policy; (2) operator-created scratch group with zero production policies/routes + one-off short-expiry setup key confined to it; (3) two disposable PVE LXCs over secnet — never loki, never a production peer; (4) PVE API access is not present on loki (reachability ≠ credentials). loki also lacks `docker`/`podman`/`wg`, which matters only if PVE staging is unavailable. |
| Live-state changes made | **None** | No peer registered, reconfigured, or deleted; no PSK generated; loki profile untouched. |

Design-intent evidence (not live proof): `aiOS-master-design.md:70` requires
removing the permissive default full-mesh policy; `xcloud.yaml:993-1089`
defines the intended groups; `xcloud.yaml:179-204` the mesh ranges.

## Next operator prerequisites (in order)

1. Restore dashboard reachability from the workstation or issue a read-scoped
   PAT into the SOPS/OpenBao secret plane (never chat/git).
2. Decide G1 (phone OS inventory → MDM or abort) and G2 (fenrir persistence model).
3. Create the isolated scratch group + one-off setup key; confirm PVE LXC staging access.
4. Re-run gates; only then generate + vault a PSK (plan Phase 1) and cut over (Phase 4).

## 2026-12-07 (later) — retest after operator reported network restored

- Local side up: internet OK (`https://api.netbird.io/` → 404, exit 0), secnet
  gateway/ping OK, PVE asgard `:8006` → 200.
- NetBird server path still down: `https://netbird.xcloud.gg/` → 000 (exit 28);
  direct `10.69.69.4:8080/8081/443` all → 000 (exit 28). loki daemon stayed
  active but went Management/Signal **Disconnected** with `wt0` absent (it had
  been Connected earlier the same day; daemon auto-retries — do not restart or
  edit loki's profile per skill non-negotiables).
- Second retest same day (operator: "back up"): loki daemon self-recovered —
  Management+Signal Connected, `wt0` restored (100.69.69.134), relays 4/4 —
  but dashboard/API HTTPS still times out (`netbird.xcloud.gg` :443/:33073/
  :8080 and `api.netbird.xcloud.gg` all → 000), and mesh peers still
  NO-REPLY/`0/0`. Management endpoint loki uses is not identifiable from
  unprivileged probes (config is root-owned in `/var/lib/netbird/`). Live-export
  gate remains **BLOCKED** pending the real API base URL + PAT.
- Gate effect: live-export gate remains **BLOCKED**; prerequisites unchanged.
  Next check belongs server-side (yggdrasil VM / bifrost proxies on asgard),
  reachable only via PVE console credentials the operator holds.
- Root-cause probe 2026-12-07 12:28 CET (scoped pave grant, read-only script
  `~/.scripts/netbird-investigate.sh`): loki's `/var/lib/netbird/default.json`
  shows **ManagementURL = https://api.netbird.io:443 — NetBird CLOUD**, not the
  self-hosted yggdrasil server (10.69.69.4, design-only, allow_from
  bifrost-hq/gjallarbru-hq per xcloud.yaml:888-897). `PreSharedKey set = False`,
  `RosenpassEnabled/Permissive = True` (matches skill non-negotiable: don't touch
  Rosenpass). Management flapped Connected↔Disconnected within minutes; relays
  0/1 during the flap. Implication: the live peer list to reconcile against
  plan §2 lives on the cloud account (app.netbird.io), and loki may be design
  drift (absent from xcloud.yaml hosts list, cloud-enrolled). Live-export gate
  stays **BLOCKED** pending: (1) operator decision which plane is authoritative
  for the mesh, (2) PAT for that plane in the secret plane.
- 12:35 CET: loki daemon now reports **NeedsLogin** (cloud SSO session
  expired/revoked; wt0 gone; daemon active but unauthenticated). Re-login is an
  operator action (`netbird up` SSO or setup key via secret plane) — not done
  by the agent (live-peer re-auth). Until re-authenticated, loki contributes
  nothing to the live mesh and any cutover timer on it is moot.
- 21:5x CET, advisor PLAN (Tinsel Alpha) verdict **ADJUST — hybrid A**: no
  purge/reinstall; fresh one-off setup key, in-place re-register via
  `~/.scripts/approve.sh` (hardened: polls to Connected-or-timeout, exits
  non-zero on NeedsLogin, prints new peer IP/groups facts). Findings adopted:
  (1) an old plaintext setup key sits in `~/.bash_history:43` — never reuse,
  hygiene item for the operator (history is user-owned; rotation makes it moot);
  (2) setup-key enrollment creates a NEW cloud peer — IP may differ from
  100.69.69.134, old SSO peer entry lingers until manually deleted after the
  new one works; (3) `~/.config/netbird/bb94….state.json` vanished (dir mtime
  21:50, `active_profile.txt` now a profile hash) — UI state churns
  independently of the daemon; re-check after registration. Post-fix
  verification: `netbird status` + wt0, investigate-script diff (Rosenpass
  flags must not flip), restart test, then record new IP/groups in plan §2
  before any PSK staging touches loki.
- 2026-12-08 ~02:4x CET — advisor DONE review of `netbird-restore.sh`:
  **ADJUST**, 4 findings, all adopted (set -e could bypass rollback on restart
  failure; success never asserted Quantum; rollback cp non-atomic/unvalidated;
  PrivateKey temp file umask-exposed). Hardened: umask 077, service stopped
  before atomic edit, JSON-validated atomic rollback, Quantum-resistance
  assertion before Done. Stub tests (fake systemctl/netbird shims, synthetic
  configs, NETBIRD_RESTORE_* env overrides): happy PASS (flags→true, exit 0),
  start-fail PASS (exit 1, rollback restored false), quantum-never-true PASS
  (exit 1, rollback), not-connected PASS (exit 1, rollback), idempotent PASS
  (exit 0), leak check PASS (PRIVKEY-TEST never in output), 0 leftover tmp
  files, `bash -n` both scripts OK (121 + 39 lines). Live execution still
  operator-gated via `~/.scripts/approve.sh`.
- 2026-12-08 ~03:0x CET — advisor DONE re-audit round 2: **ADJUST** (4
  findings, all verified and adopted): [blocker] unguarded `set -e` exits
  after stop bypassed rollback (NEED_FIX jq, chmod chain); [major] rollback
  fallback cp non-atomic + swallowed restart failure while `die` still claimed
  "rolled back"; [major] no INT/TERM handling (Ctrl-C during stop/poll window
  stranded the service); [minor] stub harness unreadable to the witness
  (/tmp) → moved to workspace. Fix: `netbird-restore.sh` rewritten (189
  lines) — umask 077, EXIT/INT/TERM traps with exactly-once rollback, guarded
  post-stop failures, honest `fail_summary` (never claims a rollback that did
  not happen; "SERVICE NOT RUNNING" when restart fails). New workspace harness
  `~/.scripts/netbird-restore-stub-test.sh` (9 cases, asserts exit + flags +
  service state): 9/9 PASS incl. advisor's three VERIFY NEXT cases.
  **Self-caught evidence defect:** first harness run's SIGINT case was a false
  pass (non-interactive shell backgrounds & children with SIGINT ignored-on-
  entry → trap never installed → kill did nothing → script timed out via its
  own 90s path, exit 1). Harness fixed (`set -m` job control; production is
  unaffected — approve.sh runs the script in the foreground) and case 9
  tightened to require exit 130 + INTERRUPTED line; re-run PASSes genuinely.
  Live execution still operator-gated via `~/.scripts/approve.sh`.
- 2026-12-08 ~03:3x CET — advisor DONE round 3: **ADJUST** (2 major, 1 minor,
  1 nit — all verified and adopted): [major] SIGINT during `systemctl stop`
  stranded the service (STOPPED=1 was set only after stop returned; bash
  defers the trap until the command completes → on_signal saw STOPPED=0);
  [major] rollback not signal-proof (traps cleared before rollback; second
  Ctrl-C could kill bash mid-restore); [minor] direct-fallback + SIGTERM
  untested; [nit] TERM exited 130 instead of 143. Fixes: STOPPED=1 **before**
  the stop call; `trap '' INT TERM` as rollback's first line (signal-proof
  restore+restart); SIGTERM→143; harness extended to 13 cases (fake stop/
  restart sleeps, rollback-chmod failure mode). Full re-run: **13/13 PASS**,
  leak check PASS, `bash -n` OK (200 + 39 + 243 lines). Case 12 proves the
  second Ctrl-C is ignored (exactly one INTERRUPTED line, rollback completed,
  service started). Live execution still operator-gated via
  `~/.scripts/approve.sh`.
- Advisor `DONE` witness (fresh, Tinsel Alpha): **PROCEED**, findings none —
  approve.sh cannot falsely report success or leak the key on any reachable
  path; live fix remains operator-gated (fresh one-off setup key +
  `~/.scripts/approve.sh`). Exposed app.netbird.io PAT pasted in chat ~21:5x:
  not used by any step; operator to revoke — advised immediately, the fix does
  not depend on it.
- 2026-12-08 ~02:00 CET — post-fix verification (operator: "loki is back on
  100.69.69.100"). `netbird status`: Profile `default` (new registration),
  Management+Signal Connected, relays 4/4, wt0 up at **100.69.69.100/24**,
  FQDN loki.xcloud.dns, lazy connection on. Deltas vs pre-incident profile:
  (1) identity break confirmed — new IP, old `.134` entry lingers (operator to
  delete after confirming new peer); (2) **Quantum resistance flipped
  true(permissive) → false** — re-registration dropped Rosenpass; `netbird up`
  in 0.84.1 exposes no rosenpass flag (docs ahead of binary), so re-enable
  would be GUI or root `default.json` edit — operator decision, and per skill
  non-negotiable it must not coincide with any PSK cutover window;
  (3) Peers count 0/0 → **0/3**: three peers are now in the network map (sign
  auto-groups landed) but none connected; pinging .5/.9/.10/.16/.134 woke
  nothing — check dashboard for peer approval, group membership, and which
  plane the HQ fleet is actually on (cloud vs yggdrasil, still unresolved).
  Still outstanding: root investigate diff (ManagementURL/Rosenpass/PSK
  unchanged), restart-persistence test, PAT revocation, old-peer deletion.
- 2026-12-08 ~04:0x CET — advisor DONE round 4 (fresh, Tinsel Alpha):
  **PROCEED**, findings none — advisor loop converged (PLAN → 4×DONE →
  PROCEED). VERIFY NEXT re-confirmed in the main session: stub suite
  13/13 PASS (HARNESS-EXIT=0, leak check clean); grep confirms STOPPED=1 at
  netbird-restore.sh:153 precedes the stop call, `trap '' INT TERM` at :42
  (rollback entry), SIGTERM→143 at :110. Remaining: operator runs
  `~/.scripts/approve.sh` (restores Rosenpass + proves restart persistence);
  dashboard tasks unchanged (revoke exposed PAT, delete old .134 peer,
  identify the 3 mapped peers — 0/3 connected).
- 2026-12-08 02:54 CET — **operator ran `~/.scripts/approve.sh`: SUCCESS.**
  Script output: BEFORE false/false → AFTER true/true; ManagementURL unchanged
  (api.netbird.io:443), PreSharedKeySet false, PrivateKeyPresent true; backup
  `/root/netbird-default.json.bak-20261208025408` (0600). Independent
  verification (main session, `netbird status`): Management+Signal Connected,
  **Quantum resistance: true (permissive)**, wt0 up at 100.69.69.100/24,
  relays 4/4 (re-synced after the script's 1/1 snapshot), Peers **0/3** (map
  had synced by check time; the script's 0/0 was pre-sync). **Restart
  persistence proven**: daemon restart → Connected without login — the
  "no daily login" guarantee holds. Remaining operator items: delete backup
  when satisfied (`sudo rm -f /root/netbird-default.json.bak-20261208025408`;
  it contains the PrivateKey, root-only); revoke the exposed PAT; delete old
  `.134` peer; identify the 3 mapped peers and why 0 connect (pings to
  .5/.9/.10/.16 all NO-REPLY — groups/approval/policy or plane mismatch,
  cloud-vs-yggdrasil still unresolved). PSK Phase 0 export gate remains
  **BLOCKED** (no PAT placed; unchanged).
- 2026-12-08 ~03:1x CET — operator: "i did 1 and 2, you fix rest" (backup
  deleted, PAT revoked). **Item 4 RESOLVED locally** via `netbird status -d`
  (peer detail populated after map sync): the 3 mapped peers are
  **bifrost-hq-69-149 (100.69.69.3**, advertises Networks 10.13.37.0/24 —
  NetBird Networks `xcloud-hq-lan` already **Selected** on loki;
  `bifrost-hq-exit` 0.0.0.0/0 Not Selected), **caddy (100.69.69.13)**,
  **asgard (100.69.69.30)**. The earlier 0/3 was lazy connection plus
  pinging the stale §2 inventory IPs (.5/.9/.10/.16 — not on this account's
  map at all). After pinging the real peers: **3/3 Connected, P2P,
  1.9-3.6ms, fresh handshakes**. Two findings: (a) all 3 report "remote
  didn't enable quantum resistance" — loki's **permissive** Rosenpass is
  load-bearing; strict mode would have partitioned loki from its entire
  visible fleet; (b) **§2 inventory ≠ live cloud account** — odin/thor/
  sleipnir/volund/baldr/fenrir are absent from loki's map; the Phase 0 live
  export must rebuild the peer list before any PSK scoping. **Item 3 (delete
  old .134 peer) is dashboard/API-only** — the CLI cannot delete account
  peers (`netbird deregister` removes only THIS peer); operator:
  app.netbird.io → Peers → old loki @100.69.69.134 → Delete (cosmetic — the
  entry is invisible to loki's policy map either way). PSK Phase 0 export
  gate remains **BLOCKED** (no PAT placed).
