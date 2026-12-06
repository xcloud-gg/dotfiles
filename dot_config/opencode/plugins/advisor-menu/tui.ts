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

type EditorLike = {
  plainText?: unknown
  setCursor?: unknown
  insertText?: unknown
}

type RendererLike = {
  currentFocusedRenderable?: unknown
  currentFocusedEditor?: unknown
}

// The documented TUI plugin API has no way to fill the prompt, so this uses the
// editor that has focus after a palette command runs, which is the prompt.
// That editor is an internal API: these members were exercised in a live TUI on
// OpenCode 2.4.5 and are checked on every call.
//
// - A command runs only when it starts the prompt, so text already typed is
//   kept and becomes the command's focus argument.
// - The result is read back before the toast says the command is in place.
// - Ctrl+P does not open the palette over a dialog (checked on 2.4.5 with the
//   rename-session, session-list and model-list dialogs, all of which have a
//   text field), so the prompt is what has focus after a palette choice.
//   If other code runs one of these commands while a different text field has
//   focus, the text goes to that field instead. Nothing is sent either way.
function putCommandInPrompt(context: unknown, command: string): boolean {
  const renderer = (context as { renderer?: RendererLike }).renderer
  const editor = renderer?.currentFocusedRenderable
  if (!editor || editor !== renderer?.currentFocusedEditor) return false
  const target = editor as EditorLike
  if (typeof target.plainText !== "string" || typeof target.setCursor !== "function" || typeof target.insertText !== "function") {
    return false
  }
  try {
    if (target.plainText.length > 0) {
      ;(target.setCursor as (this: unknown, line: number, column: number) => void).call(editor, 0, 0)
    }
    ;(target.insertText as (this: unknown, value: string) => void).call(editor, `${command} `)
    return typeof target.plainText === "string" && target.plainText.startsWith(command)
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
          if (putCommandInPrompt(context, checkpoint.command)) {
            context.ui.toast.show({
              variant: "info",
              message: `${checkpoint.command} now starts the prompt. Add your focus, then press Enter.`,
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
