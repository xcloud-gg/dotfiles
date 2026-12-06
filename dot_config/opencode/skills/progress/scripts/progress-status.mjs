import { closeSync, openSync, readSync } from "node:fs"
import {
  MANIFEST_LIMIT,
  activeMsFor,
  bar,
  etaFor,
  formatDuration,
  formatEta,
  mergeTasks,
  parseManifest,
  statusIcon,
  statusLabel,
  summarize,
  truncateWidth,
} from "../../../plugins/progress/logic.mjs"

const args = process.argv.slice(2)
const command = args.find((arg) => arg === "status" || arg === "render") ?? "status"
const file = args.includes("--file") ? args[args.indexOf("--file") + 1] : `${process.cwd()}/.opencode/progress.json`
const width = args.includes("--width") ? Math.max(1, Number(args[args.indexOf("--width") + 1]) || 100) : 100

function readBounded(file, limit) {
  const fd = openSync(file, "r")
  try {
    const buffer = Buffer.alloc(limit + 1)
    let total = 0
    while (total < limit + 1) {
      const bytes = readSync(fd, buffer, total, limit + 1 - total, total)
      if (bytes === 0) break
      total += bytes
    }
    if (total > limit) throw new Error("manifest too large")
    return buffer.toString("utf8", 0, total)
  } finally {
    closeSync(fd)
  }
}

try {
  let text
  try {
    text = readBounded(file, MANIFEST_LIMIT)
  } catch (error) {
    if (error.code === "ENOENT") {
      console.log("progress: no tasks")
      process.exit(0)
    }
    throw error
  }
  const parsed = parseManifest(text)
  if (!parsed.ok) throw new Error(parsed.error)
  const now = Date.now()
  const tasks = mergeTasks(parsed.tasks, [], now)
  const summary = summarize(tasks, [], now)
  if (!tasks.length) {
    console.log("progress: no tasks")
    process.exit(0)
  }
  const current = summary.current
  const line = `${statusIcon(current.status, 0, false)} ${summary.done}/${summary.total} ${bar(summary.percent, 12, 0, false, current.status)} ${summary.percent ?? "--"}% | ETA ${formatEta(summary.eta)} | project ${formatDuration(summary.projectTaskTime)}`
  if (command === "status") {
    console.log(truncateWidth(line, width))
    process.exit(0)
  }
  console.log(truncateWidth(`Progress — ${tasks.length} task(s) — ${summary.percent ?? "--"}% — ETA ${formatEta(summary.eta)}`, width))
  for (const task of tasks) {
    const elapsed = formatDuration(activeMsFor(task, now))
    const eta = task.status === "working" || task.status === "paused" ? formatEta(etaFor(task, now)) : formatEta(null)
    const row = `${statusIcon(task.status, 0, false)} ${truncateWidth(task.title, 28)} ${bar(task.total > 0 ? Math.round((task.done / task.total) * 100) : null, 12, 0, false, task.status)} ${task.total > 0 ? `${Math.round((task.done / task.total) * 100)}%` : "--"} ${elapsed} elapsed ${eta} ETA ${statusLabel(task.status)}`
    console.log(truncateWidth(row, width))
  }
} catch (error) {
  console.error(`progress: ${error.message}`)
  process.exit(2)
}
