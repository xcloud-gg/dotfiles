// Advisor menu for the Ctrl+P palette.
//
// Shows the single `/advisor` auto-routing command (and `@advisor <model>`
// override hint) for the operator to type. The menu never fills the prompt,
// sends a prompt, or starts an advisor. This OpenCode version gives a menu
// plugin no way to tell the prompt apart from another text field, so it leaves
// typing, sending, and advising to the operator and to the advisor skill.
import { Plugin } from "@opencode/plugin/tui"

const ENTRY = {
  id: "consult",
  title: "Advisor: Consult (auto checkpoint + model)",
  command: "/advisor",
} as const

export default Plugin.define({
  id: "advisor.menu",
  setup(context) {
    context.keymap.layer(() => ({
      mode: "global",
      commands: [
        {
          id: `advisor.menu.${ENTRY.id}`,
          title: ENTRY.title,
          group: "Advisor",
          palette: true,
          enabled: () => true,
          run: () => {
            context.ui.dialog.alert({
              title: ENTRY.title,
              message: [
                "Auto checkpoint + best cross-vendor seat:",
                `  ${ENTRY.command} [focus]`,
                "Pin a model or checkpoint:",
                "  @advisor gemini 4 neon [focus]",
                "  /advisor done [focus]",
                "  /advisor panel [question]",
              ].join("\n"),
            })
          },
        },
      ],
    }))
  },
})
