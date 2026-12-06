// Advisor menu for the Ctrl+P palette.
//
// Each entry puts the matching `/advisor/<checkpoint>` command into the prompt
// for the operator to review and send. It never submits the prompt or starts
// an advisor itself: the command and the advisor skill keep that contract.
import { Plugin } from "@opencode/plugin/tui"

const CHECKPOINTS = [
  { id: "plan", title: "Advisor: Plan review", command: "/advisor/plan" },
  { id: "blind", title: "Advisor: Blind plan review", command: "/advisor/blind" },
  { id: "stuck", title: "Advisor: Stuck", command: "/advisor/stuck" },
  { id: "done", title: "Advisor: Final check", command: "/advisor/done" },
  { id: "panel", title: "Advisor: Panel", command: "/advisor/panel" },
] as const

type RendererLike = {
  currentFocusedRenderable?: unknown
  currentFocusedEditor?: unknown
}

// The documented TUI plugin API has no way to fill the prompt, so this uses the
// renderer's focused editor, which is the composer right after a palette
// command runs. That is an internal API: it was verified in a live TUI on
// OpenCode 2.4.5 (home screen and inside an open session) and is
// feature-detected on every call. Two limits follow from using the focused
// editor: if another text field has focus when the palette closes, the text
// goes there, and if the prompt already has text, the command is added at the
// cursor rather than at the start.
function insertIntoComposer(context: unknown, text: string): boolean {
  const renderer = (context as { renderer?: RendererLike }).renderer
  const target = renderer?.currentFocusedRenderable
  if (!target || target !== renderer?.currentFocusedEditor) return false
  const insert = (target as { insertText?: unknown }).insertText
  if (typeof insert !== "function") return false
  try {
    ;(insert as (this: unknown, value: string) => void).call(target, text)
    return true
  } catch {
    return false
  }
}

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
          if (insertIntoComposer(context, `${checkpoint.command} `)) {
            context.ui.toast.show({
              variant: "info",
              message: `${checkpoint.command} is in the prompt. Add your focus, then press Enter.`,
            })
            return
          }
          context.ui.dialog.alert({
            title: checkpoint.title,
            message: `This OpenCode build does not let a plugin fill the prompt. Type this instead:\n${checkpoint.command}`,
          })
        },
      })),
    }))
  },
})
