---
name: Sweep
description: Use when asked to sweep, audit, or health-check the OpenCode setup — inspect global config, CLI/TUI settings, skills, commands, agents, plugins, MCP servers and runtime logs, producing a severity-ranked report of errors, deprecated settings, and unoptimized knobs.
---

# Sweep

Audit the OpenCode installation for errors, deprecated settings, and
unoptimized configuration. Read-only by default: report findings first, apply
fixes only after the user approves them.

## When to use

- "Sweep my OpenCode setup", "audit my config", "what's broken or deprecated here?"
- Periodic health checks after an OpenCode upgrade or a bulk skill/plugin/MCP install.

## Scope

| Area | Path | Checks |
| --- | --- | --- |
| Config | `~/.config/opencode/opencode.jsonc` | Schema validity, deprecated fields, `$schema` present, permission-rule ordering and overlaps, model pins that resolve, MCP timeouts sane |
| CLI/TUI | `~/.config/opencode/cli.json`, `tui.jsonc` if present (absence is a valid result, not an error to chase) | Valid keys per the CLI config schema; flag files V2 no longer reads |
| Skills | `~/.config/opencode/skills/*/SKILL.md` | Frontmatter (name, trigger-style description), relative links and `references/`/`scripts/` targets exist, stale pins or removed-feature references, duplication with AGENTS.md |
| Commands | `~/.config/opencode/commands/**` | Frontmatter, referenced skills/agents/commands still exist |
| Agents | `~/.config/opencode/agents/*.md` | Model pins resolve to configured providers, mode/permission shapes valid |
| Plugins | `~/.config/opencode/plugins/` | Entry points exist, actually loaded (config or logs), no load errors |
| MCP | `opencode mcp list` + config | Connected vs needs-auth, version pins current, timeouts |
| Runtime | `opencode service status`, `~/.local/share/opencode/log/opencode.log` | Startup errors/warnings, failed plugin or MCP loads |

## Workflow

1. Inventory each area (`ls`, counts, anything unexpected).
2. Fan out one read-only subagent per area group — config + CLI/TUI;
   skills+commands; agents+plugins+MCP+logs. Follow the `swarm` skill for
   briefs and reconciliation.
3. Verify every claimed finding against the actual file or command output
   before it enters the report.
4. Classify: blocker (breaks startup or usage), major (wrong behavior or
   deprecation), minor (works but unoptimized), nit (style).
5. Report severity-ordered with `path:line` evidence and a concrete fix per
   finding. Ask before applying.

## Don't

- Don't edit anything during a sweep unless fixes were approved.
- Don't report a finding you did not verify with a file read or command output.
- Don't flag an intentional pin as stale without checking comments and whether
  a newer version actually exists.
- Don't paste secrets, tokens, or request bodies from logs into the report.

## Report

End with: counts per severity, the top three fixes worth doing now, and what
was explicitly not checked (and why).
