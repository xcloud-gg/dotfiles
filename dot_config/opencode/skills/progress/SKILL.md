---
name: Progress Board
description: Use when the operator invokes /progress or asks by ID for task progress, percent done, ETA, worktime, or a worktree progress board; update the task manifest with progress.sh and open /progress.
metadata:
  opencode/autoinvoke: false
---

# Progress board

`/progress` opens an animated board for tasks in the current worktree. The
footer shows a compact statusbar. The manifest is
`<worktree>/.opencode/progress.json`; child sessions supply live state and the
manifest supplies percent, ETA, and task effort.

## Workflow

Consecutive shell calls do not share variables — put the assignment at the top
of every block that uses it:

```sh
P=~/.config/opencode/skills/progress/scripts/progress.sh
```

1. Add tasks:
   ```sh
   P=~/.config/opencode/skills/progress/scripts/progress.sh
   "$P" add --id auth-refactor --title "Refactor auth" --total 10 --session ses_x
   ```
2. Update progress as work happens:
   ```sh
   P=~/.config/opencode/skills/progress/scripts/progress.sh
   "$P" update --id auth-refactor --done 4
   "$P" update --id auth-refactor --status paused
   ```
3. Open `/progress` or check the footer. `r` refreshes, `j/k` scroll, `esc`
   returns to the previous view (the originating session when one exists).
4. Reopen a terminal task only intentionally:
   ```sh
   P=~/.config/opencode/skills/progress/scripts/progress.sh
   "$P" reopen --id auth-refactor
   ```

## Rules

- Use the CLI for every write. It locks, validates, and atomically replaces the
  file; never hand-edit the JSON or write concurrently without the lock.
- `done <= total`; keep counts finite and nonnegative.
- `finished` and `failed` are terminal. A busy session cannot resurrect them;
  only `reopen` does.
- `activeMs` excludes the current working segment; `activeSince` tracks it.
- Titles must not contain control characters, newlines, or secrets.
- Report task effort, not unique session wall time. `sessionTaskTime` and
  `projectTaskTime` sum task ledgers; shared sessions can overlap.
- `PROGRESS_NO_ANIMATE=1` disables animation only; elapsed and ETA still update.
- Do not invent percent or ETA. Leave `total` at 0 for an indeterminate bar.

## Manifest

See `references/manifest-schema.md`. Default path:
`$PWD/.opencode/progress.json`; override with `--file`.

## Verify

```sh
node --test ~/.config/opencode/plugins/progress/logic.test.mjs
bash -n ~/.config/opencode/skills/progress/scripts/progress.sh
bash ~/.config/opencode/skills/progress/scripts/test-progress.sh
~/.config/opencode/skills/progress/scripts/progress.sh status
opencode plugin list | grep progress
```

Report the task counts, overall percent, ETA, session/project task effort, and
any observed-only fallback. Do not claim a task is done unless its manifest
status says so.
