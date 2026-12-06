// Pure progress-board logic. Dependency-free so Node can unit-test it.
// The manifest is the source of truth for task effort; session timestamps are
// only a labelled fallback and never enter project totals.

export const MANIFEST_LIMIT = 256 * 1024
export const MAX_TITLE = 120
export const MAX_ID = 64
export const STATUSES = ["working", "paused", "finished", "failed"]
const SESSION_WORKING = new Set(["busy", "active", "running", "retry"])
const SPINNER = ["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"]

export function hasControl(text) {
  for (const ch of text) {
    const c = ch.codePointAt(0)
    if (c < 32 || (c >= 127 && c <= 159)) return true
  }
  return false
}

export function finiteNonNegative(value) {
  return Number.isFinite(value) && value >= 0
}

export function validActiveSince(value) {
  return value === null || (Number.isFinite(value) && value > 0)
}

export function activeSinceValid(value) {
  return Number.isFinite(value) && value > 0
}

export function validId(id) {
  return typeof id === "string" && /^[A-Za-z0-9._-]{1,64}$/.test(id)
}

export function validateTask(raw) {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) return { ok: false, error: "task must be an object" }
  if (!validId(raw.id)) return { ok: false, error: "invalid task id" }
  if (typeof raw.title !== "string" || raw.title.length === 0 || Array.from(raw.title).length > MAX_TITLE) {
    return { ok: false, error: "invalid task title" }
  }
  if (hasControl(raw.title)) return { ok: false, error: "task title contains control characters" }
  const status = raw.status === undefined ? "working" : raw.status
  if (!STATUSES.includes(status)) return { ok: false, error: "invalid task status" }
  const total = raw.total === undefined ? 0 : raw.total
  const done = raw.done === undefined ? 0 : raw.done
  if (!finiteNonNegative(total) || !finiteNonNegative(done)) return { ok: false, error: "invalid task counts" }
  if (done > total) return { ok: false, error: "done exceeds total" }
  const etaSeconds = raw.etaSeconds === undefined ? null : raw.etaSeconds
  if (etaSeconds !== null && !finiteNonNegative(etaSeconds)) return { ok: false, error: "invalid etaSeconds" }
  const activeMs = raw.activeMs === undefined ? 0 : raw.activeMs
  if (!finiteNonNegative(activeMs)) return { ok: false, error: "invalid activeMs" }
  const activeSince = raw.activeSince === undefined ? null : raw.activeSince
  if (!validActiveSince(activeSince)) return { ok: false, error: "invalid activeSince" }
  const sessionId = raw.sessionId === undefined ? null : raw.sessionId
  if (sessionId !== null && (typeof sessionId !== "string" || !/^ses/.test(sessionId))) {
    return { ok: false, error: "invalid sessionId" }
  }
  const startedAt = raw.startedAt === undefined ? null : raw.startedAt
  if (startedAt !== null && !finiteNonNegative(startedAt)) return { ok: false, error: "invalid startedAt" }
  return {
    ok: true,
    task: {
      id: raw.id,
      title: raw.title,
      status,
      total,
      done,
      etaSeconds,
      activeMs,
      activeSince,
      sessionId,
      startedAt,
    },
  }
}

export function validateManifest(value) {
  if (!value || typeof value !== "object" || Array.isArray(value)) return { ok: false, error: "manifest must be an object" }
  if (value.version !== 1) return { ok: false, error: "unsupported manifest version" }
  if (!Array.isArray(value.tasks)) return { ok: false, error: "tasks must be an array" }
  const ids = new Set()
  const tasks = []
  for (const raw of value.tasks) {
    const result = validateTask(raw)
    if (!result.ok) return result
    if (ids.has(result.task.id)) return { ok: false, error: "duplicate task id" }
    ids.add(result.task.id)
    tasks.push(result.task)
  }
  return { ok: true, tasks }
}

export function parseManifest(text) {
  if (new TextEncoder().encode(text).length > MANIFEST_LIMIT) return { ok: false, error: "manifest too large" }
  let value
  try {
    value = JSON.parse(text)
  } catch {
    return { ok: false, error: "manifest is not valid JSON" }
  }
  return validateManifest(value)
}

export function activeMsFor(task, now) {
  let ms = task.activeMs ?? 0
  if (task.status === "working" && activeSinceValid(task.activeSince)) {
    ms += Math.max(0, now - task.activeSince)
  }
  return ms
}

// Rebase the active segment before a status change. Accrue only when the prior
// state was working and activeSince is a valid positive timestamp.
export function transition(task, nextStatus, now) {
  if (!STATUSES.includes(nextStatus)) return { ...task }
  if (nextStatus === task.status) return { ...task }
  let activeMs = task.activeMs ?? 0
  if (task.status === "working" && activeSinceValid(task.activeSince)) {
    activeMs += Math.max(0, now - task.activeSince)
  }
  const next = { ...task, activeMs, activeSince: null, status: nextStatus }
  if (nextStatus === "working") {
    next.activeSince = now
    if (next.startedAt === null || next.startedAt === undefined) next.startedAt = now
  }
  return next
}

export function startTask(task, now) {
  return transition(task, "working", now)
}

export function etaFor(task, now) {
  if (task.etaSeconds !== null && Number.isFinite(task.etaSeconds)) return Math.max(0, task.etaSeconds)
  if (task.total > 0 && task.done > 0 && task.done < task.total) {
    const ms = activeMsFor(task, now)
    if (ms > 0) {
      const remaining = task.total - task.done
      return Math.max(0, Math.round((remaining * ms) / task.done / 1000))
    }
  }
  return null
}

export function normalizeSessionStatus(value) {
  if (typeof value === "string") return value
  return value?.type ?? null
}

export function mergeTasks(manifestTasks, sessions, now) {
  const byId = new Map((sessions || []).map((s) => [s.id, s]))
  const used = new Set()
  const tasks = []
  for (const task of manifestTasks) {
    let status = task.status
    let sessionState = null
    const session = task.sessionId ? byId.get(task.sessionId) : null
    if (task.sessionId) {
      if (session) {
        used.add(session.id)
        sessionState = session.statusType || session.outcome || null
      } else {
        sessionState = "missing"
      }
    }
    let merged = { ...task }
    if (task.status !== "finished" && task.status !== "failed") {
      if (session) {
        if (session.outcome === "failed") status = "failed"
        else if (session.outcome === "succeeded") status = "finished"
        else if (session.outcome === "interrupted") status = "paused"
        else if (SESSION_WORKING.has(session.statusType)) status = "working"
      }
      if (status !== task.status) {
        const busy = Number.isFinite(session?.time?.busy) ? session.time.busy : null
        const created = Number.isFinite(session?.time?.created) ? session.time.created : null
        const idle = Number.isFinite(session?.time?.idle) ? session.time.idle : null
        const updated = Number.isFinite(session?.time?.updated) ? session.time.updated : null
        const at = status === "working" ? busy ?? created : idle ?? updated
        if (activeSinceValid(at)) merged = transition(task, status, at)
        else merged = { ...task, status, activeSince: null }
      }
    }
    tasks.push({ ...merged, sessionState })
  }
  for (const session of sessions || []) {
    if (used.has(session.id)) continue
    const status =
      session.outcome === "failed" ? "failed"
      : session.outcome === "succeeded" ? "finished"
      : SESSION_WORKING.has(session.statusType) ? "working"
      : "paused"
    const created = Number.isFinite(session.time?.created) ? session.time.created : null
    const busy = Number.isFinite(session.time?.busy) ? session.time.busy : created
    const idle = Number.isFinite(session.time?.idle) ? session.time.idle : null
    const updated = Number.isFinite(session.time?.updated) ? session.time.updated : null
    let activeMs = 0
    let activeSince = null
    if (status === "working") {
      activeSince = activeSinceValid(busy) ? busy : activeSinceValid(created) ? created : null
    } else {
      const end = idle ?? updated
      const start = busy ?? created
      if (activeSinceValid(end) && activeSinceValid(start)) activeMs = Math.max(0, end - start)
    }
    const rawTitle = session.title || session.id
    tasks.push({
      id: session.id,
      title: hasControl(rawTitle) ? session.id : rawTitle,
      status,
      total: 0,
      done: 0,
      etaSeconds: null,
      sessionId: session.id,
      startedAt: created,
      activeMs,
      activeSince,
      observed: true,
    })
  }
  return tasks
}

export function sumActive(tasks, predicate, now) {
  return tasks.filter(predicate).reduce((sum, task) => sum + activeMsFor(task, now), 0)
}

export function sessionTaskTime(tasks, familyIDs, now) {
  const family = new Set(familyIDs || [])
  return sumActive(tasks, (t) => Boolean(t.sessionId) && family.has(t.sessionId), now)
}

export function projectTaskTime(tasks, now) {
  return sumActive(tasks, (t) => !t.observed, now)
}

export function observedSessionTime(tasks, now) {
  return sumActive(tasks, (t) => Boolean(t.observed), now)
}

export function summarize(tasks, familyIDs, now) {
  const counted = tasks.filter((t) => t.total > 0)
  const total = counted.reduce((sum, t) => sum + t.total, 0)
  const done = counted.reduce((sum, t) => sum + t.done, 0)
  const counts = { working: 0, paused: 0, finished: 0, failed: 0 }
  for (const task of tasks) counts[task.status] = (counts[task.status] ?? 0) + 1
  const current = tasks.find((t) => t.status === "working" || t.status === "paused") || tasks[0] || null
  const eta = current && (current.status === "working" || current.status === "paused") ? etaFor(current, now) : null
  return {
    total,
    done,
    percent: total > 0 ? Math.round((done / total) * 100) : null,
    counts,
    current,
    eta,
    sessionTaskTime: sessionTaskTime(tasks, familyIDs, now),
    projectTaskTime: projectTaskTime(tasks, now),
    observedSessionTime: observedSessionTime(tasks, now),
  }
}

export function bar(percent, width, tick, animate, status) {
  const p = Math.max(0, Math.min(100, percent ?? 0))
  const filled = Math.round((p / 100) * width)
  const chars = `${"█".repeat(filled)}${"░".repeat(width - filled)}`.split("")
  if (animate && status === "working") chars[Math.abs(tick) % width] = "▓"
  return `[${chars.join("")}]`
}

export function statusIcon(status, tick, animate) {
  if (status === "working") return animate ? SPINNER[Math.abs(tick) % SPINNER.length] : "●"
  if (status === "paused") return "⏸"
  if (status === "finished") return "✔"
  if (status === "failed") return "✖"
  return "•"
}

export function statusLabel(status) {
  return status || "unknown"
}

export function charWidth(code) {
  if (code === 0x200b || code === 0x200c || code === 0x200d || code === 0xfeff) return 0
  if (
    (code >= 0x0300 && code <= 0x036f) ||
    (code >= 0x1ab0 && code <= 0x1aff) ||
    (code >= 0x1dc0 && code <= 0x1dff) ||
    (code >= 0x20d0 && code <= 0x20ff) ||
    (code >= 0xfe00 && code <= 0xfe0f) ||
    (code >= 0xfe20 && code <= 0xfe2f)
  ) return 0
  if (
    (code >= 0x1100 && code <= 0x115f) ||
    (code >= 0x2e80 && code <= 0xa4cf) ||
    (code >= 0xac00 && code <= 0xd7a3) ||
    (code >= 0xf900 && code <= 0xfaff) ||
    (code >= 0xfe30 && code <= 0xfe4f) ||
    (code >= 0xff00 && code <= 0xff60) ||
    (code >= 0xffe0 && code <= 0xffe6) ||
    (code >= 0x1f300 && code <= 0x1faff) ||
    (code >= 0x20000 && code <= 0x3fffd)
  ) return 2
  return 1
}

const segmenter = typeof Intl !== "undefined" && Intl.Segmenter ? new Intl.Segmenter("en", { granularity: "grapheme" }) : null

export function graphemes(text) {
  if (segmenter) return [...segmenter.segment(text)].map((part) => part.segment)
  return Array.from(text)
}

export function graphemeWidth(grapheme) {
  const points = [...grapheme]
  const codes = points.map((point) => point.codePointAt(0))
  if (codes.some((code) => code === 0x200d)) return 2
  if (
    codes.some(
      (code) =>
        code === 0x20e3 ||
        (code >= 0x1f1e6 && code <= 0x1f1ff) ||
        (code >= 0x1f3fb && code <= 0x1f3ff) ||
        (code >= 0x1f300 && code <= 0x1faff) ||
        (code >= 0x2600 && code <= 0x27bf)
    )
  ) return 2
  let width = 0
  for (const code of codes) width += charWidth(code)
  return width
}

export function displayWidth(text) {
  let width = 0
  for (const grapheme of graphemes(text)) width += graphemeWidth(grapheme)
  return width
}

export function truncateWidth(text, maxWidth) {
  if (maxWidth <= 1) return "…"
  if (displayWidth(text) <= maxWidth) return text
  let out = ""
  let width = 0
  for (const grapheme of graphemes(text)) {
    const w = graphemeWidth(grapheme)
    if (width + w > maxWidth - 1) break
    out += grapheme
    width += w
  }
  return `${out}…`
}

export function formatDuration(ms) {
  if (!Number.isFinite(ms) || ms < 0) return "--"
  const seconds = Math.floor(ms / 1000)
  if (seconds < 60) return `${seconds}s`
  const minutes = Math.floor(seconds / 60)
  if (minutes < 60) return `${minutes}m`
  const hours = Math.floor(minutes / 60)
  if (hours < 24) {
    const rest = minutes % 60
    return rest ? `${hours}h ${rest}m` : `${hours}h`
  }
  const days = Math.floor(hours / 24)
  return `${days}d ${hours % 24}h`
}

export function formatEta(seconds) {
  return seconds === null || !Number.isFinite(seconds) ? "--" : formatDuration(seconds * 1000)
}
