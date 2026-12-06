// Advisor menu for the Ctrl+P palette.
//
// Each entry names the `/advisor/<checkpoint>` command for the operator to
// type. The menu never fills the prompt, sends a prompt or starts an advisor.
// This OpenCode version gives a menu plugin no way to tell the prompt apart
// from another text field, so it leaves typing, sending and advising to the
// operator and to the advisor skill.
import { Plugin } from "@opencode/plugin/tui"

const CHECKPOINTS = [
  { id: "plan", title: "Advisor: Plan review", command: "/advisor/plan" },
  { id: "blind", title: "Advisor: Blind plan review", command: "/advisor/blind" },
  { id: "stuck", title: "Advisor: Stuck", command: "/advisor/stuck" },
  { id: "done", title: "Advisor: Final check", command: "/advisor/done" },
  { id: "panel", title: "Advisor: Panel", command: "/advisor/panel" },
] as const

export default Plugin.define({
  id: "advisor.menu",
  setup(context) {
    context.keymap.layer(() => ({
      mode: "global",
      commands: CHECKPOINTS.map((checkpoint) => ({
        id: `advisor.menu.${checkpoint.id}`,
        title: checkpoint.title,
        group: "Advisor",
        palette: true,
        enabled: () => true,
        run: () => {
          context.ui.dialog.alert({
            title: checkpoint.title,
            message: `Type this in the prompt, then add your focus:\n${checkpoint.command}`,
          })
        },
      })),
    }))
  },
})
