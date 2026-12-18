# OpenCode global setup

A curated, V2-native configuration for OpenCode V2 (2.5.x). Everything here is
global and applies to every project.

## Layout

```text
~/.config/opencode/
├── opencode.jsonc      # server config: model, permissions, MCP, compaction
├── cli.json            # terminal UI preferences
├── AGENTS.md           # global operating instructions (always loaded)
├── .gitignore          # keeps service.json and logs out of git
├── agents/             # 14 agent files (plus built-in build/plan/explore/general)
├── commands/           # 25 slash commands (single auto-routing /advisor)
├── plugins/            # local plugins including the single-entry Advisor palette menu
└── skills/             # 42 skills (35 general + 7 native Google agents-cli stage skills)
```

`service.json` is written by the environment, not by this setup. It holds a
machine-local password in cleartext, is mode `600`, and is listed in
`.gitignore`. Do not copy it, print it, or commit it.

## Agents

| Agent | Mode | Model | Use |
| --- | --- | --- | --- |
| `build` | primary | `console-deepseek/deepseek-flash` (default) | Default implementation agent |
| `lead` | primary | `console-deepseek/deepseek-flash` | Orchestrates large tasks and delegates |
| `plan` | primary | `console-deepseek/deepseek-flash` (default) | Read-only exploration and planning |
| `architect` | subagent | `opencode/muse-ember-1.1-free` | Design options, tradeoffs, implementation plans |
| `designer` | subagent | `opencode/muse-ember-1.1-free` | Design intent, ASCII diagrams, ADRs, discrepancy records, handoffs in the target workspace |
| `reviewer` | subagent | `opencode/nemotron-3.5-lightning-free` | Cross-vendor severity-ranked code review |
| `security` | subagent | `opencode/nemotron-3.5-lightning-free` | Cross-vendor adversarial security audit |
| `debugger` | subagent | `opencode/nemotron-3.5-lightning-free` | Root-cause debugging with a regression test |
| `advisor` | subagent | `google/gemini-4-neon` (default; auto-routed per task + live vendor via `/advisor` or `@advisor <model>`) | Cross-vendor second opinion |
| `tester` | subagent | `opencode/nemotron-3.5-lightning-free` | Focused tests and verification |
| `refactorer` | subagent | `opencode/nemotron-3.5-lightning-free` | Behavior-preserving refactors |
| `docs` | subagent | `console-deepseek/deepseek-flash` | READMEs, API docs, ADRs, changelogs |
| `frontend` | subagent | `opencode/nemotron-3.5-lightning-free` | UI implementation and browser verification |
| `data` | subagent | `opencode/nemotron-3.5-lightning-free` | SQL, schemas, migrations, analysis |
| `devops` | subagent | `opencode/nemotron-3.5-lightning-free` | CI, containers, infrastructure |
| `researcher` | subagent | `opencode/subq-savant-1.4-free` | Current docs and prior art |
| `explore` | subagent | `console-deepseek/deepseek-flash` | Fast codebase search and mapping |
| `general` | subagent | `console-deepseek/deepseek-flash` | Multi-step background tasks |

### Cost-aware routing

The default is a cheap, fast executor (`console-deepseek/deepseek-flash`). Stronger models are pinned
only where they pay off — architecture, adversarial review, and auto-routed
advisor seats (`/advisor` picks checkpoint + best funded cross-vendor model
dynamically from the live session vendor; `@advisor <model>` overrides). Every
chat model ID in the table above answered a real request on 2026-12-09. No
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
