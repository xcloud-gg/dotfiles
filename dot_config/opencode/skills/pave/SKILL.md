---
name: Pave (goal-scoped unlock)
description: Use when the operator invokes pave to authorize you to obtain whatever access you need to finish their goal — a time-boxed, auto-expiring sudo window — rather than asking for approval on every step
---

# Pave — operator-invoked, goal-scoped authorization

`pave` is NOT a permanent grant. It is a **window the operator opens for a
specific goal**: when they invoke it, you may obtain (or already hold) temporary
full sudo, do whatever the goal requires, and the access vanishes when the
window ends.

Two ways to get that access, depending on the goal:

- **Unlock (default)** — the operator runs `sudo pave-unlock <minutes>`. You get
  time-boxed full sudo for exactly that window and self-serve everything inside
  it. Use this when the goal needs arbitrary privileged work (installs, service
  changes, reading logs, user/group changes, etc.).
- **Scoped grant** — for a goal that needs only one narrow command or script,
  generate a precise grant with the bundled generator (below) instead of a full
  window.

## Default flow — the unlock window

1. The operator invokes you (for example `@pave` / `/pave`) with a goal.
2. You plan what you need to do and estimate a time window.
3. Hand the operator ONE command to open the window:
   ```sh
   sudo pave-unlock 30      # 30 minutes (or another duration, default 60)
   ```
4. Inside the window, run whatever the goal needs with `sudo -n <cmd>` — no
   password, no per-command approval.
5. When done (or when time runs out), the grant is gone. The sudoers rule
   carries an absolute `NOTAFTER` deadline, so a reboot cannot extend it. Ask
   the operator to run `sudo pave-unlock lock` early if you finish sooner; the
   systemd timer only removes the file afterwards.

`pave-unlock` requires `PAVE_USER` (or `SUDO_USER` from sudo); direct root
invocation without an explicit account is refused rather than assuming a
hard-coded user.

One-time setup (operator runs once, ever):

```sh
sudo install -o root -g root -m 0755 ~/.config/opencode/skills/pave/pave-unlock /usr/local/sbin/pave-unlock
```

After updating this skill, refresh the installed copy and check parity:

```sh
sudo install -o root -g root -m 0755 ~/.config/opencode/skills/pave/pave-unlock /usr/local/sbin/pave-unlock
cmp ~/.config/opencode/skills/pave/pave-unlock /usr/local/sbin/pave-unlock   # must be silent
```

`xcloud-dots doctor` warns when the installed helper differs from the
dotfiles version.

## Rules you must follow inside a window

- Only take actions that serve the operator's stated goal. Do not use the window
  for unrelated changes, and do not extend it beyond the goal without asking.
- Keep the catastrophic firewall regardless: the approval gate and firebreaks
  live in `AGENTS.md`, and the OpenCode permission layer enforces ask/deny for
  them. Honor both inside the window.
- Never write new sudoers grants or a self-service bootstrap. Within the window
  that would be technically possible — do not.
- Prefer `sudo -n` (fails loudly if the grant is missing or expired) over `sudo`
  (which would block on a password prompt).

## Scoped alternative — when only one narrow thing is needed

Generate a precise, reviewable grant with the bundled generator:

```sh
~/.config/opencode/skills/pave/pave.sh \
  --scope folder|file --target /abs/path \
  --duration once|always|time [--minutes N]
```

It prints a sudoers fragment plus the exact stage/review/verify/activation
commands. Activation copies the candidate into root-owned `/var/lib/pave`,
prints its sha256, validates that staged copy, and atomically moves it into
`/etc/sudoers.d`; never install from the user-writable `/tmp` candidate. Use it
when:

- the goal needs exactly one command/script, and
- a full window is more authority than the goal justifies.

For a script grant, run it as `sudo <script>` — never `sudo bash <script>`
(which bypasses the rule; the same prohibition is stated in `AGENTS.md`).

## Guiding principle

Least privilege for the goal: prefer a scoped grant for a single command, and the
time-boxed unlock for general work. Never permanent full root unless the operator
separately and explicitly asks for it.

## Verify and report

After the window closes (or is locked early), confirm expiry with a failing
`sudo -n true` (non-zero exit proves the grant is gone), and report the goal
outcome, what the window touched, and whether `sudo pave-unlock lock` was run.
