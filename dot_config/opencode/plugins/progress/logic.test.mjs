import test from "node:test";
import assert from "node:assert/strict";
import {
  MANIFEST_LIMIT,
  activeMsFor,
  bar,
  displayWidth,
  etaFor,
  formatDuration,
  mergeTasks,
  normalizeSessionStatus,
  parseManifest,
  projectTaskTime,
  sessionTaskTime,
  statusIcon,
  summarize,
  transition,
  truncateWidth,
  validateManifest,
} from "./logic.mjs";

const task = (overrides = {}) => ({
  id: "t1",
  title: "Task one",
  status: "working",
  total: 10,
  done: 4,
  etaSeconds: null,
  activeMs: 1000,
  activeSince: 1000,
  sessionId: null,
  startedAt: 1000,
  ...overrides,
});

test("valid task is normalized", () => {
  const result = validateManifest({ version: 1, tasks: [task()] });
  assert.equal(result.ok, true);
  assert.equal(result.tasks[0].total, 10);
});

test("control characters and long titles are rejected", () => {
  assert.equal(validateManifest({ version: 1, tasks: [task({ title: "bad\u001b[31m" })] }).ok, false);
  assert.equal(validateManifest({ version: 1, tasks: [task({ title: "x".repeat(121) })] }).ok, false);
});

test("done cannot exceed total and activeSince must be positive", () => {
  assert.equal(validateManifest({ version: 1, tasks: [task({ done: 11 })] }).ok, false);
  assert.equal(validateManifest({ version: 1, tasks: [task({ activeSince: 0 })] }).ok, false);
  assert.equal(validateManifest({ version: 1, tasks: [task({ activeSince: null })] }).ok, true);
});

test("oversized manifest is rejected before parsing", () => {
  const huge = JSON.stringify({ version: 1, tasks: [] }).padEnd(MANIFEST_LIMIT + 1, " ");
  assert.equal(parseManifest(huge).ok, false);
});

test("malformed JSON is rejected", () => {
  assert.equal(parseManifest("{").ok, false);
});

test("working to paused accrues the active segment once", () => {
  const paused = transition(task({ activeMs: 1000, activeSince: 1000 }), "paused", 5000);
  assert.equal(paused.activeMs, 5000);
  assert.equal(paused.activeSince, null);
  assert.equal(paused.status, "paused");
});

test("repeated pause and paused-to-finished do not jump", () => {
  const paused = transition(task({ activeMs: 1000, activeSince: null, status: "paused" }), "paused", 9999999999999);
  assert.equal(paused.activeMs, 1000);
  const finished = transition(paused, "finished", 9999999999999);
  assert.equal(finished.activeMs, 1000);
  assert.equal(finished.activeSince, null);
  const failed = transition(paused, "failed", 9999999999999);
  assert.equal(failed.activeMs, 1000);
});

test("invalid activeSince is ignored instead of adding epoch time", () => {
  const zero = transition(task({ activeMs: 1000, activeSince: 0 }), "paused", 9999999999999);
  assert.equal(zero.activeMs, 1000);
  const nullSince = transition(task({ activeMs: 1000, activeSince: null }), "paused", 9999999999999);
  assert.equal(nullSince.activeMs, 1000);
});

test("reopen preserves accumulated time and starts a new segment", () => {
  const finished = task({ status: "finished", activeMs: 5000, activeSince: null });
  const reopened = transition(finished, "working", 10000);
  assert.equal(reopened.activeMs, 5000);
  assert.equal(reopened.activeSince, 10000);
  assert.equal(reopened.status, "working");
});

test("active time includes only a valid working segment", () => {
  assert.equal(activeMsFor(task({ activeMs: 1000, activeSince: 1000 }), 5000), 5000);
  assert.equal(activeMsFor(task({ status: "paused", activeMs: 1000, activeSince: 1000 }), 5000), 1000);
});

test("busy session cannot resurrect a terminal task", () => {
  const tasks = mergeTasks(
    [task({ status: "finished", sessionId: "ses_a" })],
    [{ id: "ses_a", statusType: "busy", outcome: null, time: { created: 1 } }],
    5000
  );
  assert.equal(tasks[0].status, "finished");
});

test("retry normalizes to working and missing sessions keep manifest state", () => {
  const retry = mergeTasks(
    [task({ status: "paused", sessionId: "ses_a" })],
    [{ id: "ses_a", statusType: "retry", outcome: null, time: { created: 1 } }],
    5000
  );
  assert.equal(retry[0].status, "working");
  const missing = mergeTasks(
    [task({ status: "working", sessionId: "ses_missing" })],
    [],
    5000
  );
  assert.equal(missing[0].status, "working");
  assert.equal(missing[0].sessionState, "missing");
});

test("session outcome transitions a non-terminal task", () => {
  const failed = mergeTasks(
    [task({ status: "working", sessionId: "ses_a" })],
    [{ id: "ses_a", statusType: "idle", outcome: "failed", time: { created: 1, updated: 5000 } }],
    5000
  );
  assert.equal(failed[0].status, "failed");
  const done = mergeTasks(
    [task({ status: "working", sessionId: "ses_a" })],
    [{ id: "ses_a", statusType: "idle", outcome: "succeeded", time: { created: 1, updated: 5000 } }],
    5000
  );
  assert.equal(done[0].status, "finished");
});

test("session completion accrues the working segment", () => {
  const tasks = mergeTasks(
    [task({ activeMs: 1000, activeSince: 1000, sessionId: "ses_a" })],
    [{ id: "ses_a", statusType: "idle", outcome: "succeeded", time: { created: 1, updated: 11000 } }],
    11000
  );
  assert.equal(tasks[0].status, "finished");
  assert.equal(tasks[0].activeMs, 11000);
});

test("retry resumes a paused task with a fresh active segment", () => {
  const tasks = mergeTasks(
    [task({ status: "paused", activeMs: 1000, activeSince: null, sessionId: "ses_a" })],
    [{ id: "ses_a", statusType: "retry", outcome: null, time: { created: 1, busy: 9000 } }],
    9000
  );
  assert.equal(tasks[0].status, "working");
  assert.equal(tasks[0].activeSince, 9000);
});

test("session completion is stable across repeated merges", () => {
  const session = { id: "ses_a", statusType: "idle", outcome: "succeeded", time: { created: 1000, busy: 1000, idle: 11000, updated: 11000 } };
  const first = mergeTasks([task({ activeMs: 1000, activeSince: 1000, sessionId: "ses_a" })], [session], 11000);
  const later = mergeTasks([task({ activeMs: 1000, activeSince: 1000, sessionId: "ses_a" })], [session], 61000);
  assert.equal(first[0].activeMs, 11000);
  assert.equal(later[0].activeMs, 11000);
});

test("retry resume is stable across repeated merges", () => {
  const session = { id: "ses_a", statusType: "retry", outcome: null, time: { created: 1000, busy: 2000 } };
  const first = mergeTasks([task({ status: "paused", activeMs: 1000, activeSince: null, sessionId: "ses_a" })], [session], 5000);
  const later = mergeTasks([task({ status: "paused", activeMs: 1000, activeSince: null, sessionId: "ses_a" })], [session], 9000);
  assert.equal(first[0].activeSince, 2000);
  assert.equal(later[0].activeSince, 2000);
  assert.equal(activeMsFor(first[0], 5000), 4000);
  assert.equal(activeMsFor(later[0], 9000), 8000);
});

test("observed sessions have nonzero working and finished time", () => {
  const working = mergeTasks(
    [],
    [{ id: "ses_a", title: "Child", statusType: "busy", outcome: null, time: { created: 1000, busy: 2000 } }],
    5000
  );
  assert.equal(working[0].activeSince, 2000);
  assert.equal(activeMsFor(working[0], 5000), 3000);
  const finished = mergeTasks(
    [],
    [{ id: "ses_a", title: "Child", statusType: "idle", outcome: "succeeded", time: { created: 1000, busy: 2000, idle: 4000 } }],
    5000
  );
  assert.equal(finished[0].activeMs, 2000);
});

test("observed titles with control characters fall back to the id", () => {
  const tasks = mergeTasks(
    [],
    [{ id: "ses_a", title: "bad\u001b[31m", statusType: "busy", outcome: null, time: { created: 1 } }],
    0
  );
  assert.equal(tasks[0].title, "ses_a");
});

test("invalid session timestamps still apply the status", () => {
  const done = mergeTasks(
    [task({ activeMs: 1000, activeSince: 1000, sessionId: "ses_a" })],
    [{ id: "ses_a", statusType: "idle", outcome: "succeeded", time: { created: 0, updated: 0 } }],
    5000
  );
  assert.equal(done[0].status, "finished");
  assert.equal(done[0].activeMs, 1000);
  assert.equal(done[0].activeSince, null);
  const retry = mergeTasks(
    [task({ status: "paused", activeMs: 1000, activeSince: null, sessionId: "ses_a" })],
    [{ id: "ses_a", statusType: "retry", outcome: null, time: { created: 0, busy: 0 } }],
    5000
  );
  assert.equal(retry[0].status, "working");
  assert.equal(retry[0].activeSince, null);
});

test("grapheme-aware width", () => {
  assert.equal(displayWidth("👨‍👩‍👧"), 2);
  assert.equal(displayWidth("e\u0301"), 1);
  assert.equal(displayWidth("👍🏽"), 2);
  assert.equal(displayWidth("🇺🇸"), 2);
  assert.equal(displayWidth("1️⃣"), 2);
  assert.ok(displayWidth(truncateWidth("👨‍👩‍👧abc", 2)) <= 2);
});

test("explicit null is rejected for non-nullable fields", () => {
  assert.equal(validateManifest({ version: 1, tasks: [task({ status: null })] }).ok, false);
  assert.equal(validateManifest({ version: 1, tasks: [task({ total: null })] }).ok, false);
  assert.equal(validateManifest({ version: 1, tasks: [task({ done: null })] }).ok, false);
  assert.equal(validateManifest({ version: 1, tasks: [task({ activeMs: null })] }).ok, false);
});

test("session-only tasks are observed and excluded from project task effort", () => {
  const tasks = mergeTasks([], [{ id: "ses_a", title: "Child", statusType: "busy", outcome: null, time: { created: 1 } }], 5000);
  assert.equal(tasks[0].observed, true);
  assert.equal(projectTaskTime(tasks, 5000), 0);
});

test("task effort sums per task and never double-counts a shared session", () => {
  const a = task({ id: "a", sessionId: "ses_a", activeMs: 1000, activeSince: null, status: "paused" });
  const b = task({ id: "b", sessionId: "ses_a", activeMs: 2000, activeSince: null, status: "paused" });
  const tasks = mergeTasks([a, b], [{ id: "ses_a", statusType: "idle", outcome: null, time: { created: 1 } }], 0);
  assert.equal(sessionTaskTime(tasks, ["ses_a"], 0), 3000);
  assert.equal(projectTaskTime(tasks, 0), 3000);
});

test("explicit and computed ETA", () => {
  assert.equal(etaFor(task({ etaSeconds: 30 }), 0), 30);
  assert.equal(etaFor(task({ total: 10, done: 5, activeMs: 5000, activeSince: null, status: "paused" }), 0), 5);
});

test("summary counts, percent, and current task", () => {
  const summary = summarize(
    [
      task({ id: "a", status: "working", total: 10, done: 5 }),
      task({ id: "b", status: "finished", total: 10, done: 10, activeSince: null }),
    ],
    [],
    0
  );
  assert.equal(summary.total, 20);
  assert.equal(summary.done, 15);
  assert.equal(summary.percent, 75);
  assert.equal(summary.counts.working, 1);
  assert.equal(summary.counts.finished, 1);
  assert.equal(summary.current.id, "a");
});

test("animated bar and status icons", () => {
  const animated = bar(50, 10, 3, true, "working");
  assert.ok(animated.includes("▓"));
  assert.equal(bar(50, 10, 3, false, "finished").includes("▓"), false);
  assert.equal(statusIcon("paused", 0, true), "⏸");
  assert.equal(statusIcon("finished", 0, true), "✔");
  assert.equal(statusIcon("failed", 0, true), "✖");
});

test("display width and truncation handle CJK and emoji", () => {
  assert.equal(displayWidth("ab"), 2);
  assert.ok(displayWidth("中文") > displayWidth("ab"));
  assert.ok(displayWidth("🙂") >= 2);
  assert.ok(truncateWidth("中文中文中文", 7).endsWith("…"));
  const narrow = truncateWidth("x".repeat(100), 20);
  assert.ok(displayWidth(narrow) <= 20);
});

test("session status adapter accepts strings and objects", () => {
  assert.equal(normalizeSessionStatus("running"), "running");
  assert.equal(normalizeSessionStatus({ type: "running" }), "running");
  assert.equal(normalizeSessionStatus(null), null);
});

test("running observed sessions are working", () => {
  const tasks = mergeTasks(
    [],
    [{ id: "ses_a", title: "Child", statusType: "running", outcome: null, time: { created: 1, busy: 2 } }],
    5
  );
  assert.equal(tasks[0].status, "working");
  assert.equal(tasks[0].activeSince, 2);
});

test("paused manifest tasks resume on a running session", () => {
  const tasks = mergeTasks(
    [task({ status: "paused", activeMs: 1000, activeSince: null, sessionId: "ses_a" })],
    [{ id: "ses_a", statusType: "running", outcome: null, time: { created: 1, busy: 2 } }],
    5
  );
  assert.equal(tasks[0].status, "working");
  assert.equal(tasks[0].activeSince, 2);
});

test("terminal tasks have no ETA", () => {
  const summary = summarize([task({ status: "finished", etaSeconds: 30, activeSince: null })], [], 0)
  assert.equal(summary.eta, null)
});

test("duration formatting", () => {
  assert.equal(formatDuration(5000), "5s");
  assert.equal(formatDuration(120000), "2m");
  assert.equal(formatDuration(3600000), "1h");
});
