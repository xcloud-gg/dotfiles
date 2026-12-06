# Progress manifest schema

Path: `<worktree>/.opencode/progress.json`. One file per worktree. Add it to the
worktree `.gitignore`; it is local state.

```json
{
  "version": 1,
  "tasks": [
    {
      "id": "auth-refactor",
      "title": "Refactor auth",
      "status": "working",
      "total": 10,
      "done": 4,
      "etaSeconds": 120,
      "sessionId": "ses_x",
      "startedAt": 1796537698799,
      "activeMs": 240000,
      "activeSince": 1796538000000
    }
  ]
}
```

## Fields

| Field | Type | Rules |
| --- | --- | --- |
| `id` | string | 1–64 chars, `[A-Za-z0-9._-]`, unique |
| `title` | string | 1–120 code points, no C0/C1 controls or newlines, no secrets |
| `status` | enum | `working`, `paused`, `finished`, `failed` |
| `total` | number | finite, ≥0 |
| `done` | number | finite, ≥0, ≤`total` |
| `etaSeconds` | number/null | finite, ≥0; null means compute from rate |
| `sessionId` | string/null | optional child session, starts with `ses` |
| `startedAt` | number/null | wall-clock epoch ms metadata |
| `activeMs` | number | accumulated active time, excludes the current segment |
| `activeSince` | number/null | positive epoch ms while working, otherwise null |

## Active time

Displayed task effort:

`activeMs + (status == working && activeSince > 0 ? max(0, now-activeSince) : 0)`

Transitions:

- start/reopen → `activeSince = now`, keep `activeMs`
- pause/finish/fail → `activeMs += max(0, now-activeSince)` only when the prior
  status was working and `activeSince > 0`; then `activeSince = null`
- repeated pause/fail and `paused → finished` add nothing
- `activeSince` 0, null, or invalid never adds epoch time

## Aggregation

- `sessionTaskTime`: sum of task effort for tasks linked to the current session
  family.
- `projectTaskTime`: sum of task effort for all manifest tasks.
- `observedSessionTime`: process-local session fallback, labelled separately and
  never added to project task effort.

## Concurrency

The CLI takes `fcntl.flock` on `.opencode/progress.lock` before reading, holds it
through validation and `os.replace`, uses a unique temp file in the same
directory, and removes it on failure. Readers do not lock.

## Limits

Manifest ≤256 KiB, checked before and after reading. Malformed and unreadable
files are errors, never treated as an empty board.
