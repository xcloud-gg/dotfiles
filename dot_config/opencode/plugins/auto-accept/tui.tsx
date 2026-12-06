import { Plugin } from "@opencode/plugin/tui"
import { createSignal } from "solid-js"
import { handlePermissionAsked } from "./logic.mjs"

// Session-scoped auto-accept. Off by default, never persisted, never approves
// `metadata.required` requests, and only for the root session captured when the
// operator runs /auto.
export default Plugin.define({
  id: "auto.accept",
  setup(context) {
    const [on, setOn] = createSignal(false)
    const [label, setLabel] = createSignal("")
    let enabledRoot = ""
    // Permanent for this TUI process: permission.replied does not clear it, so
    // a duplicate or replayed permission.asked cannot trigger a second reply.
    const attempted = new Set()

    let indicatorReady = false
    try {
      context.ui.slot({
        append: "prompt.footer.status",
        render: () => (on() ? <text fg="#ffcc00">AUTO {label()}</text> : null),
      })
      indicatorReady = true
    } catch {
      indicatorReady = false
    }

    const rootOf = (sessionID) => {
      if (!sessionID) return undefined
      try {
        return context.data.session.root(sessionID)
      } catch {
        return undefined
      }
    }

    const stopAsked = context.data.on("permission.asked", (event) => {
      void handlePermissionAsked({
        auto: on(),
        enabledRoot,
        rootOf,
        event: event.data,
        attempted,
        reply: (data) =>
          context.client.session.permission.reply({
            sessionID: data.sessionID,
            requestID: data.id,
            decision: "once",
          }),
        onError: () =>
          context.ui.toast.show({
            message: "Auto-accept reply failed; review the permission manually.",
            variant: "error",
          }),
      })
    })

    const toggle = () => {
      if (!indicatorReady) {
        context.ui.toast.show({
          message: "AUTO unavailable: footer indicator could not be registered",
          variant: "error",
        })
        return
      }

      if (on()) {
        setOn(false)
        setLabel("")
        enabledRoot = ""
        context.ui.toast.show({ message: "Auto-accept OFF (this session)", variant: "info" })
        return
      }

      const route = context.ui.router.current()
      if (route.type !== "session") {
        context.ui.toast.show({
          message: "Open a session first, then run /auto",
          variant: "warning",
        })
        return
      }

      const root = rootOf(route.sessionID)
      if (!root) {
        context.ui.toast.show({
          message: "Could not resolve this session's root",
          variant: "warning",
        })
        return
      }

      const title = context.data.session.get(root)?.title ?? root.slice(0, 8)
      enabledRoot = root
      setLabel(`(${title})`)
      setOn(true)
      context.ui.toast.show({
        message: `Auto-accept ON for ${title}. Existing prompts stay manual.`,
        variant: "warning",
      })
    }

    context.keymap.layer(() => ({
      mode: "global",
      commands: [
        {
          id: "auto.accept.toggle",
          title: "Auto-accept permissions (this session)",
          group: "Permissions",
          slash: { name: "auto" },
          palette: true,
          bind: "ctrl+alt+a",
          enabled: () => true,
          run: toggle,
        },
      ],
    }))

    return () => {
      stopAsked()
    }
  },
})
