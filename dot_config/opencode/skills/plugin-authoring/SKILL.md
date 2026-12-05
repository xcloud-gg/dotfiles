---
name: Plugin Authoring
description: Build OpenCode V2 server, TUI, GUI, and RPC plugins with tools, hooks, transforms, and safe lifecycle handling
---

# Plugin authoring

Use when extending OpenCode itself with a local or published plugin.

## Shape

```text
plugins/my-plugin/
├── package.json      # name, type: module, exports, dependency @opencode/plugin
├── index.ts          # server part, default export
├── tui.tsx           # optional TUI part
└── gui-experimental.cjs
```

A local directory without `package.json` loads `server.ts`, `index.ts`, `tui.tsx`,
or `rpc.ts` by file name. Global plugins live in `~/.config/opencode/plugins/`
and load automatically.

```ts
import { Plugin } from "@opencode/plugin"

export default Plugin.define({
  id: "my-plugin",
  async setup(ctx) {
    // register transforms, tools, hooks, or subscribe to events
    return () => {
      // cleanup: abort subscriptions, clear timers
    }
  },
})
```

## Capabilities

- `ctx.tool.transform` — add or update tools with a JSON schema and executor.
- `ctx.session.hook("context" | "prompt" | "compaction" | "title" | "generate")`
  — modify outgoing requests or admitted prompts.
- `ctx.event.subscribe({ types, signal })` — react to server events.
- `ctx.agent`, `ctx.command`, `ctx.skill`, `ctx.mcp`, `ctx.reference` transforms —
  register definitions.
- `ctx.storage` — durable JSON scoped to the plugin.
- `ctx.permission.assert` — enforce the user's permission rules from a tool.

## Rules

- Always cooperate with cancellation: pass `context.signal` to `fetch`, abort
  event streams in the cleanup function, and clear timers.
- Keep transforms cheap and repeatable; they replay on reload.
- Never log secrets or full prompts.
- A plugin runs with server authority. Validate every input and fail closed.
- Test with a real session: load, exercise the feature, reload config, and check
  `~/.local/share/opencode/log/opencode.log` for load errors.
- Pin `@opencode/plugin` to a compatible version when publishing; the V1
  `@opencode-ai/plugin` API is not compatible with V2.

## Local install

Put the directory under `~/.config/opencode/plugins/` (auto-discovered) or add
its path to `plugins` in `opencode.jsonc`. Verify with `opencode plugin list`.
