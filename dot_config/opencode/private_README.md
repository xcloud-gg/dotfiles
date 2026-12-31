# OpenCode global setup

A curated, V2-native configuration for OpenCode V2 (2.7.x). Everything here is
global and applies to every project.

## Layout

```text
~/.config/opencode/
├── opencode.jsonc      # server config: model, permissions, MCP, compaction
├── cli.json            # terminal UI preferences
├── AGENTS.md           # global operating instructions (always loaded)
├── .gitignore          # keeps service.json and logs out of git
├── agents/             # 20 configured agent files (plus built-in build/plan/explore/general)
├── commands/           # 25 slash commands (single auto-routing /advisor)
├── plugins/            # local plugins including the single-entry Advisor palette menu
└── skills/             # 70 skill directories
```

`service.json` is written by the environment, not by this setup. It holds a
machine-local password in cleartext, is mode `600`, and is listed in
`.gitignore`. Do not copy it, print it, or commit it.

## Agents

### Configured agents (`agents/*.md`)

| Agent | Mode | Model | Use |
| --- | --- | --- | --- |
| `advisor` | subagent | `openai/gpt-6.3-astra` | Cross-vendor advisor (single seat; caller auto-routes or overrides the model via /advisor or @advisor). Rea… |
| `architect` | subagent | `opencode/muse-ember-1.1-free` | Designs implementation plans, architecture, and tradeoff analyses without editing code |
| `data` | subagent | `opencode/nemotron-3.5-lightning-free` | Handles SQL, schemas, migrations, queries, and data analysis safely |
| `debugger` | subagent | `opencode/nemotron-3.5-lightning-free` | Finds root causes of bugs with reproduction, evidence, and a minimal verified fix |
| `designer` | subagent | `opencode/muse-ember-1.1-free` | Turns a design brief into ASCII diagrams, design docs, ADRs, discrepancy records, and handoffs in the confi… |
| `devops` | subagent | `opencode/nemotron-3.5-lightning-free` | Handles CI, containers, infrastructure, and deployment with rollback plans |
| `docs-writer` | subagent | `opencode/flint-v1.1-free` | Writes and edits Markdown documentation/specifications only. Preserves structure and terminology; every cla… |
| `docs` | subagent | `opencode/nemotron-3.5-lightning-free` | Writes and maintains READMEs, API docs, ADRs, guides, and changelogs |
| `frontend` | subagent | `opencode/nemotron-3.5-lightning-free` | Builds and verifies frontend UI with accessibility, responsiveness, and real browser checks |
| `implementer` | subagent | `opencode/deepseek-v4.1-flash-free` | Bounded coding subagent: smallest correct diff, existing conventions, tests actually run, evidence reported. |
| `lead` | primary | `opencode/nemotron-3.5-lightning-free` | Orchestrates large tasks by delegating exploration, implementation, review, and verification |
| `loki` | primary | `opencode/nemotron-3.5-lightning-free` | Main agent and host maintainer for **loki** (Debian 13 + Hyprland): workstation health, chezmoi dotfiles, desktop/tooling, power/thermal, host troubleshooting. This is the global `default_agent` on this host. Canonical file: `/opt/xcloud/agents/open-loki-agent/.opencode/agents/loki.md`; `agents/loki.md` here is a chezmoi-managed symlink to it. Project folder: `~/xCloud/loki` → `/opt/xcloud/agents/open-loki-agent`. |
| `refactorer` | subagent | `opencode/nemotron-3.5-lightning-free` | Performs safe, behavior-preserving refactors with tests after each step |
| `researcher` | subagent | `opencode/muse-ember-1.1-free#high` | Read-only evidence synthesis across local files and the web. Cites sources, separates fact from inference,… |
| `reviewer` | subagent | `opencode/muse-ember-1.1-free#medium` | Read-only code/diff reviewer. Severity-ordered findings with file:line evidence; never edits, never approve… |
| `security-reviewer` | subagent | `opencode/muse-ember-1.1-free#max` | Read-only security review of diffs and live host state: secrets, sudo/systemd, permissions, network exposur… |
| `security` | subagent | `opencode/nemotron-3.5-lightning-free` | Audits code and configuration for security vulnerabilities and unsafe defaults |
| `tester` | subagent | `opencode/nemotron-3.5-lightning-free` | Writes and repairs tests, then runs the narrowest meaningful verification |
| `troubleshooter` | subagent | `opencode/muse-ember-1.1-free#max` | Diagnosis-first debugging on this host: reproduce, rank hypotheses, find root cause. Read-only; hands minim… |
| `xcloud` | primary | `opencode/muse-ember-1.1-free#high` | Default primary xcloud (the CEO agent). Classifies requests, delegates to specialist subagents, synthesizes… |

### Built-in agents (no `agents/*.md` file)

| Agent | Mode | Model | Use |
| --- | --- | --- | --- |
| `build` | primary | `opencode/nemotron-3.5-lightning-free` (root default) | Default implementation agent |
| `plan` | primary | `opencode/nemotron-3.5-lightning-free` (root default) | Read-only exploration and planning |
| `explore` | subagent | `opencode/nemotron-3.5-lightning-free` (opencode.jsonc agents map) | Fast codebase search and mapping |
| `general` | subagent | `opencode/nemotron-3.5-lightning-free` (opencode.jsonc agents map) | Multi-step background tasks |

### Cost-aware routing

The default is a cheap, fast executor (`opencode/nemotron-3.5-lightning-free`). Stronger models are pinned
only where they pay off — architecture, adversarial review, and auto-routed
advisor seats (`/advisor` picks checkpoint + best funded cross-vendor model
dynamically from the live session vendor; `@advisor <model>` overrides). Every
chat model ID in the table above answered a real request on 2026-12-31. No
image-generation model is pinned: testing one costs money, and OpenCode picks an
image model automatically when none is set. The paid `opencode/*` IDs and the
preferred image model stay listed in the routing table until the workspace has
credits. See `skills/advisor/references/routing-table.md` for the full
executor/advisor table, friendly aliases, and escalation ladder.

Ask for one explicitly, for example: "Use the reviewer subagent on this diff."

## Commands

`/review`, `/security`, `/test`, `/fix`, `/refactor`, `/explain`, `/docs`,
`/commit`, `/pr`, `/plan`, `/init`, `/adr`, `/perf`, `/a11y`, `/deps`,
`/changelog`, `/learn`, `/skill`, `/design`, `/research`, `/onboard`, `/memory`,
`/verify`, `/pave`, `/advisor`.

Commands that run a subagent work in the background and report back.

## Skills

Skills load on demand when their description matches the task. You can also name
one explicitly with `@skill-id`. The library covers code review, debugging, TDD,
refactoring, security, performance, API design, frontend quality, databases,
DevOps, Git, technical writing, architecture, design, incident response, verification,
MCP usage, skill authoring, plugin authoring, orchestration, migration, persistent
memory, scoped-sudo paving, cross-vendor `@advisor` second opinions, codebase
onboarding, and the seven `google-agents-cli-*` stage skills (native V2 copies in
`~/.config/opencode/skills` override the upstream compatibility copies in
`~/.agents/skills`).

## MCP servers

| Server | State | Purpose |
| --- | --- | --- |
| `context7` | connected | Current library documentation |
| `grep-app` | connected | Real code examples from public repos |
| `deepwiki` | connected | Ask questions about a public GitHub repo |
| `playwright` | connected | Headless browser automation |
| `memory` | connected | Persistent knowledge graph across sessions |
| `chrome-devtools` | connected | Chrome traces and network inspection |
| `sentry` | connected | Sentry errors, traces, and logs |

Two more servers appear in `opencode mcp list` because the environment provides
them, not this file: `xcloud_linear` (connected) and `opencode_console` (needs
authentication). They are managed by the Console config, so they are not listed
above. `xcloud_linear` carries a large tool set and instructions; if you do not
use Linear, disable it there to cut always-on context.

Enable a disabled server by removing `"disabled": true` in `opencode.jsonc`.

For authenticated GitHub work, use the `gh` CLI. It is installed and logged in
on this machine, so no GitHub MCP server is configured.

### Browser prerequisites

Playwright runs headless Chromium. This machine had no browser libraries, so the
required Debian libraries were extracted to `~/.local/playwright-libs` and wired
through `LD_LIBRARY_PATH` in `opencode.jsonc`. Chromium itself lives in
`~/.cache/ms-playwright`.

If a Playwright update changes the browser revision and it stops launching:

```sh
npx -y -p playwright@1.66.0-alpha-2026-11-18 playwright install chromium
```

Then re-check the missing libraries with `ldd` and extract any new ones into
`~/.local/playwright-libs`. `chrome-devtools` is disabled by default (flip
`disabled` on request) and runs headless when enabled.

## Notifications

`cli.json` keeps the built-in attention notifications and sound DISABLED
(`attention.notifications=false`, `attention.sound=false`): Herdr owns alerts
on this machine, and the optimize health-check enforces the false/false pair
(skills/optimize/scripts/health-check.sh). A `notify-send` wrapper was tried
and removed: it duplicated the built-in behavior and this machine has no
notification daemon, so it silently did nothing.

## What was intentionally left out

- **Third-party plugins.** Most of the current ecosystem still targets the V1
  `@opencode-ai/plugin` API. V2 changed the plugin API, so installing those
  packages can fail to load or behave unpredictably. This setup ships no
  third-party plugins. Its one local plugin is `advisor-menu`, which adds the
  Advisor group to the Ctrl+P palette; everything else is built in.
- **Heavy MCP servers.** `chrome-devtools` and `deepwiki` are enabled on
  request; both add always-on context. Set `"disabled": true` on either if the
  cost outweighs the use. GitHub work uses the `gh` CLI instead of an MCP
  server.
- **Unauthenticated direct-provider routes.** Agents are pinned explicitly to
  routes that answered a real request (see the table above and
  `tests/models-smoke.txt`) so subagents never fall back onto unconfigured
  direct API keys. `gemini-4-carbon` was retired from the roster after it hit
  100s timeouts in the coding eval.

## Safety

`opencode.jsonc` keeps a thin firebreak: it asks before destructive shell actions
(force push, `rm -rf`, deploys, publishes, shutdown/reboot), before shell commands
that reference `.env` files or dump the environment, and before reading real
`.env` files, and it denies disk formatting. Routine `sudo` runs unattended only
inside a `pave` unlock — a time-boxed, auto-expiring window the operator opens
per goal:

```sh
sudo install -o root -g root -m 0755 ~/.config/opencode/skills/pave/pave-unlock /usr/local/sbin/pave-unlock   # once
sudo pave-unlock 30                                 # open a 30-minute window for the current goal
sudo pave-unlock lock                               # close it early (optional)
```

The unlock is full root for its window, then auto-removes. The firebreak above is
pattern matching, not a sandbox. See the `pave` skill and the `Privileges &
paving` rules in `AGENTS.md`.

## Maintenance

```sh
opencode reload                 # apply config changes
opencode mcp list               # check server connections
opencode plugin list            # check loaded plugins
opencode models                 # list available models
opencode upgrade                # update OpenCode
```

When you connect a stronger model or a search provider, update `model` in
`opencode.jsonc` and set `websearch.provider` if needed.
