import { Plugin } from "@opencode/plugin/tui"
import { createEffect, createMemo, createSignal, For, Show } from "solid-js"
import { promises as fs } from "node:fs"
import { basename } from "node:path"
import {
  MANIFEST_LIMIT,
  activeMsFor,
  bar,
  displayWidth,
  etaFor,
  formatDuration,
  formatEta,
  mergeTasks,
  normalizeSessionStatus,
  parseManifest,
  statusIcon,
  statusLabel,
  summarize,
  truncateWidth,
} from "./logic.mjs"

const WORKING = "#5eff6c"
const PAUSED = "#ffcc00"
const FINISHED = "#8eff98"
const FAILED = "#ff7a4d"
const MUTED = "#8eff98"

function color(status) {
  if (status === "working") return WORKING
  if (status === "paused") return PAUSED
  if (status === "failed") return FAILED
  return FINISHED
}

function friendlyError(error) {
  if (error?.code === "ENOENT") return "no manifest"
  if (error?.code === "EACCES") return "manifest unreadable"
  return String(error?.message ?? error).slice(0, 120)
}

async function readBounded(file, limit) {
  const handle = await fs.open(file, "r")
  try {
    const stat = await handle.stat()
    if (stat.size > limit) throw new Error("manifest too large")
    const buffer = Buffer.alloc(limit + 1)
    let total = 0
    while (total < limit + 1) {
      const { bytesRead } = await handle.read(buffer, total, limit + 1 - total, total)
      if (bytesRead === 0) break
      total += bytesRead
    }
    if (total > limit) throw new Error("manifest too large")
    return buffer.toString("utf8", 0, total)
  } finally {
    await handle.close()
  }
}

function sessionsFor(context, rootID) {
  try {
    const list = context.data.session.list() ?? []
    const ids = rootID
      ? (context.data.session.family(rootID) ?? [])
      : list.map((item) => (typeof item === "string" ? item : item.id))
    const result = []
    for (const id of ids) {
      if (id === rootID) continue
      const info = context.data.session.get(id)
      if (!info) continue
      let statusType = null
      try {
        statusType = normalizeSessionStatus(context.data.session.status(id))
      } catch {
        statusType = null
      }
      result.push({
        id,
        title: info.title ?? id,
        statusType,
        outcome: info.outcome ?? null,
        time: info.time ?? {},
      })
    }
    return result
  } catch {
    return []
  }
}

function familyFor(context, rootID) {
  if (!rootID) return []
  try {
    return (context.data.session.family(rootID) ?? []).filter((id) => id !== rootID)
  } catch {
    return []
  }
}

function currentRoot(context, stored) {
  const route = context.ui.router.current()
  if (route?.type === "session") return route.sessionID
  return stored
}

export default Plugin.define({
  id: "progress.board",
  setup(context) {
    const location = context.location?.directory ?? context.data.location.default().directory
    const manifestPath = `${location}/.opencode/progress.json`
    const [state, setState] = createSignal({ loading: true, tasks: [], error: null, path: manifestPath })
    const [tick, setTick] = createSignal(0)
    const [now, setNow] = createSignal(Date.now())
    const [origin, setOrigin] = createSignal(null)
    const [rootID, setRootID] = createSignal(null)
    const [offset, setOffset] = createSignal(0)
    let disposed = false
    let generation = 0
    const animate = process.env.PROGRESS_NO_ANIMATE !== "1"

    async function load() {
      const gen = ++generation
      setOffset(0)
      setState({ loading: true, tasks: [], error: null, path: manifestPath })
      try {
        const text = await readBounded(manifestPath, MANIFEST_LIMIT)
        const parsed = parseManifest(text)
        if (disposed || gen !== generation) return
        setState({
          loading: false,
          tasks: parsed.ok ? parsed.tasks : [],
          error: parsed.ok ? null : parsed.error,
          path: manifestPath,
        })
      } catch (error) {
        if (disposed || gen !== generation) return
        if (error?.code === "ENOENT") {
          setState({ loading: false, tasks: [], error: null, path: manifestPath })
          return
        }
        setState({ loading: false, tasks: [], error: friendlyError(error), path: manifestPath })
      }
    }

    const animation = animate ? setInterval(() => setTick((value) => value + 1), 120) : null
    const clock = setInterval(() => setNow(Date.now()), 1000)
    void load()

    context.ui.slot({
      append: "prompt.footer.status",
      render: () => {
        const current = state()
        if (current.loading) return <text fg={PAUSED}>progress: loading…</text>
        if (current.error) return <text fg={FAILED}>progress: {current.error}</text>
        const root = currentRoot(context, rootID())
        const tasks = mergeTasks(current.tasks, sessionsFor(context, root), now())
        if (!tasks.length) return <text fg={FINISHED}>progress: no tasks</text>
        const summary = summarize(tasks, familyFor(context, root), now())
        const icon = statusIcon(summary.current?.status ?? "working", tick(), animate)
        const percent = summary.percent === null ? "--" : `${summary.percent}%`
        const line = `${icon} ${summary.done}/${summary.total} ${percent} | ETA ${formatEta(summary.eta)} | session ${formatDuration(summary.sessionTaskTime)} | project ${formatDuration(summary.projectTaskTime)}`
        return <text fg={WORKING}>{truncateWidth(line, Math.max(1, Math.min(120, process.stdout.columns ?? 120)))}</text>
      },
    })

    const Board = () => {
      const root = currentRoot(context, rootID())
      const boardWidth = () => Math.max(1, Math.min(100, process.stdout.columns ?? 100))
      const tasks = createMemo(() => mergeTasks(state().tasks, sessionsFor(context, root), now()))
      const summary = createMemo(() => summarize(tasks(), familyFor(context, root), now()))
      createEffect(() => {
        const count = tasks().length
        setOffset((value) => Math.min(value, Math.max(0, count - 1)))
      })
      const visible = createMemo(() => {
        const all = tasks()
        const start = Math.min(offset(), Math.max(0, all.length - 1))
        return all.slice(start, start + 20)
      })

      context.keymap.layer(() => ({
        commands: [
          { id: "progress.refresh", title: "Refresh progress", bind: "r", run: () => void load() },
          {
            id: "progress.back",
            title: "Back",
            bind: "escape",
            run: () => {
              const route = origin()
              if (route) context.ui.router.navigate(route)
              else context.ui.router.navigate({ type: "home" })
            },
          },
          { id: "progress.down", title: "Down", bind: "j", run: () => setOffset((value) => Math.min(value + 1, Math.max(0, tasks().length - 1))) },
          { id: "progress.up", title: "Up", bind: "k", run: () => setOffset((value) => Math.max(0, value - 1)) },
          { id: "progress.home", title: "Top", bind: "home", run: () => setOffset(0) },
          { id: "progress.end", title: "Bottom", bind: "end", run: () => setOffset(Math.max(0, tasks().length - 1)) },
          { id: "progress.pageup", title: "Page up", bind: "pageup", run: () => setOffset((value) => Math.max(0, value - 20)) },
          { id: "progress.pagedown", title: "Page down", bind: "pagedown", run: () => setOffset((value) => Math.min(value + 20, Math.max(0, tasks().length - 1))) },
        ],
      }))

      return (
        <box style={{ flexDirection: "column" }}>
          <text fg={WORKING}>{truncateWidth(`Worktree progress — ${basename(location)}`, boardWidth())}</text>
          <text fg={MUTED}>
            {truncateWidth(boardWidth() < 60
              ? `${summary().percent ?? "--"}% ETA ${formatEta(summary().eta)} · ${summary().counts.working}w ${summary().counts.paused}p ${summary().counts.finished}f ${summary().counts.failed}x · session ${formatDuration(summary().sessionTaskTime)} · project ${formatDuration(summary().projectTaskTime)}`
              : `${summary().counts.working} working · ${summary().counts.paused} paused · ${summary().counts.finished} finished · ${summary().counts.failed} failed · ${summary().percent ?? "--"}% · ETA ${formatEta(summary().eta)} · session task effort ${formatDuration(summary().sessionTaskTime)} · project task effort ${formatDuration(summary().projectTaskTime)} · observed ${formatDuration(summary().observedSessionTime)}`, boardWidth())}
          </text>
          <Show when={state().loading}>
            <text fg={PAUSED}>loading…</text>
          </Show>
          <Show when={state().error}>
            <text fg={FAILED}>{truncateWidth(`error: ${state().error}`, boardWidth())}</text>
          </Show>
          <Show when={!state().loading && !state().error && tasks().length === 0}>
            <text fg={FINISHED}>{truncateWidth("No tasks. Add one with ~/.config/opencode/skills/progress/scripts/progress.sh add --id ID --title TEXT.", boardWidth())}</text>
          </Show>
          <For each={visible()}>
            {(task) => {
              const percent = task.total > 0 ? Math.round((task.done / task.total) * 100) : null
              const elapsed = formatDuration(activeMsFor(task, now()))
              const eta =
                task.status === "working" || task.status === "paused"
                  ? formatEta(task === summary().current ? summary().eta : etaFor(task, now()))
                  : formatEta(null)
              const icon = statusIcon(task.status, tick(), animate)
              const pctText = percent === null ? "--" : `${percent}%`
              const status = `${statusLabel(task.status)}${task.observed ? " (observed)" : ""}`
              const line = `${icon} ${truncateWidth(task.title, 28)} ${bar(percent, 12, tick(), animate, task.status)} ${pctText} ${elapsed} elapsed ${eta} ETA ${status}`
              if (displayWidth(line) <= boardWidth()) {
                return <text fg={color(task.status)}>{line}</text>
              }
              const barWidth = Math.max(3, Math.min(12, boardWidth() - 24))
              return (
                <box style={{ flexDirection: "column" }}>
                  <text fg={color(task.status)}>{icon} {truncateWidth(task.title, Math.max(1, boardWidth() - 2))}</text>
                  <text fg={color(task.status)}>{truncateWidth(`${bar(percent, barWidth, tick(), animate, task.status)} ${pctText} ${status}`, boardWidth())}</text>
                  <text fg={color(task.status)}>{truncateWidth(`${elapsed} elapsed ${eta} ETA`, boardWidth())}</text>
                </box>
              )
            }}
          </For>
          <text fg={MUTED}>{truncateWidth(`r refresh · j/k scroll · esc back · ${manifestPath}`, boardWidth())}</text>
        </box>
      )
    }

    const unregister = context.ui.router.register({
      name: "progress",
      render: () => <Board />,
    })

    context.keymap.layer(() => ({
      mode: "global",
      commands: [
        {
          id: "progress.open",
          title: "Open progress board",
          group: "Progress",
          slash: { name: "progress" },
          palette: true,
          run: () => {
            const route = context.ui.router.current()
            setOrigin(route)
            setRootID(route.type === "session" ? route.sessionID : null)
            context.ui.router.navigate({ type: "plugin", name: "progress" })
          },
        },
      ],
    }))

    return () => {
      disposed = true
      if (animation) clearInterval(animation)
      clearInterval(clock)
      unregister?.()
    }
  },
})
