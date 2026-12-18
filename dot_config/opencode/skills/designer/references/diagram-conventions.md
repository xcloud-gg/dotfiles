# Diagram conventions

Canonical diagrams are plain-text UTF-8 `.txt` files so they diff cleanly and
render crisply in monospace terminals and Markdown blocks. Markdown may embed or
link them; the `.txt` is the truth.

## Required header

Every canonical diagram starts with a comment header (each line ≤ 100 columns):

```text
# <title> — <date>
# Sources (IDs only, never restated): <registry IDs>
# Legend: ../README.md | Discrepancies: ../../discrepancies.md
# Badge mentions (body): NOT BUILT x<n> | DEGRADED x<n> | UNVERIFIED x<n> | WITHDRAWN x<n> | PLANNED x<n>
```

## Form (`aiOS-master-design §17` visual standard)

- Use single-line UTF-8 box-drawing and arrows (`┌ ─ ┐ │ └ ┘ ├ ┤ ┬ ┴ ┼ ► ◄ ▼ ▲ ·`),
  ≤ 100 columns (target 92–99), monospace-safe, with true 2D spatial layout
  (top-down layers, side-by-side subsystem boxes, explicit arrow stems, and a
  `WHAT THIS NODE/VIEW DOES NOT HAVE/SHOW:` honesty line).
- Never put East-Asian-Wide (`W`/`F`) characters, emojis, or 2-digit circled
  glyphs (`⑩`–`⑳`) to the left of a closed box border (`│`/`┤`/`┐`/`┘`); inside
  bordered boxes use `[1]`..`[13]` and `[A]`..`[G]` so right walls align in
  every terminal and browser font.
- Every node and edge is labelled with a registry ID (for example `host.odin`,
  `net.mesh`, `port.odin.omniroute`) or a discrepancy ID (`D-###`). Never print
  literal LAN/mesh IPs, ports, VMIDs, accounts, or versions in a diagram
  (`127.0.0.1` is permitted only to denote loopback binding inside a host box).
- Loopback-only services are drawn inside their host boundary and never cross
  the mesh (`wt0`) or secnet rails.
- Disambiguate names that collide (`mimir-hq` is a DNS host, not a repository or workspace path).

## Status badges

| Badge | Meaning |
|---|---|
| `[NOT BUILT]` | Target design approved; host/service not provisioned yet |
| `[PLANNED]` | Proposed guest/tier not yet deployed |
| `[DEGRADED]` | Live host operating below design invariants (e.g. `wt0` absent) |
| `[UNVERIFIED]` | Peer/capability pending a discovery or hardware gate |
| `[WITHDRAWN]` | Retired design stream kept only as negative-space guard |

## Changes

For a changed topology, show a BEFORE / AFTER pair (each ≤ 100 columns) followed
by a change table: `File | Before | After | Why | Rollback`.
