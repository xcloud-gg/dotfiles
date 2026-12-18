# Review gates and handoff template

## Deterministic checks (before any human/agent review)

The designer has no shell; run what read/grep allows and list the rest as exact
commands for the lead.

- Every cited registry ID exists in the canonical registry (`~/.config/opencode`
  is not the registry; for xCloud work use
  `~/xCloud/xcloud-docs/registry/xcloud.yaml`; the workspace copy
  `~/xCloud/xcloud.yaml` may diverge — see unified design D-02; never cite it as
  canonical), or is explicitly badged `[PLANNED]` / `[UNVERIFIED]`.
- No literal LAN/mesh IPs, ports, VMIDs, accounts, or versions restated outside
  quoted discrepancy evidence (`127.0.0.1` permitted only for loopback concept).
  Suggested lead-run validator: `python3 ~/xCloud/xcloud-docs/tools/boxcheck.py --baseline ~/xCloud/xcloud-docs/tools/boxcheck-baseline.txt <files>`.
- Every canonical `.txt` diagram uses UTF-8 box-drawing (`┌─┐│└┘├┤┬┴┼►◄▼▲`),
  has aligned vertical walls, no East-Asian-Wide glyphs or `⑩`–`⑳` before a
  closed box border, and ≤100 columns.
- Badge tokens match exact legend spelling (`[NOT BUILT]`, `[PLANNED]`,
  `[DEGRADED]`, `[UNVERIFIED]`, `[WITHDRAWN]`) and header counts match body
  tokens exactly.
- Relative links resolve; claim labels (Verified / Planned / Absent / Disputed /
  Unverified) present with sources and dates.

## Specialist review gates

| Design touches | Gate |
|---|---|
| Code approach, file touch points, sequencing | `architect` |
| Auth, network exposure, secrets, trust boundaries | `security` |
| Approved design, prose polish | `docs` (technical-writing) |
| Rendered UI or game UI/UX implementation | `frontend` |

A material edit after a gate voids that gate; re-run the checks and re-route.

## Handoff packet template

`handoff/<YYYY-MM-DD>-<slug>.md`:

```markdown
# Handoff — <title> (< infra | studio | mixed >)
Status: draft | in-review | approved
## Outcome (one sentence)
## Scope / Non-goals
## Inputs (registry IDs, specs, discrepancies — link, do not copy values)
## Artifacts (diagrams, DD records, specs)
## Acceptance checks (exact commands + expected results)
## Rollback
## Open questions / disputed items (D-### links)
```
