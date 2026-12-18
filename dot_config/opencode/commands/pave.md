---
description: Give the agent scoped passwordless sudo for a folder, file, or script (once, always, or time-limited), then use it
---

Pave a carefully scoped passwordless-sudo path so the agent can install or run
something itself. Prompt: $ARGUMENTS

Load the `pave` skill and follow its flow exactly:

1. State the risk plainly (folder grants are root-equivalent if the agent can
   write there; `sudo bash <script>` bypasses a file grant; sudoers has no
   native expiry).
2. Recommend the safer option first (exact-argument allowlist > file grant >
   folder grant).
3. Ask interactively with the `question` tool: scope (folder / file) and
   duration (once / always / time-limited, and the number of minutes).
4. Verify the target (folder not agent-writable; file has shebang and +x).
5. Run `~/.config/opencode/skills/pave/pave.sh` to generate the fragment, then
   hand the operator the one-time install + verify + expiry commands.

Never request `NOPASSWD: ALL` or wildcard command arguments yourself — a broad
grant is acceptable only as an explicit, separately confirmed operator decision
(see AGENTS.md) — and never apply a sudoers change yourself; only the operator
can.
