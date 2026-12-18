# Scope and safety

## Default allowlist

Only these paths may be changed without a new operator decision:

- `~/.config/opencode/**`
- `~/.config/herdr/**`
- `~/.config/kitty/kitty.conf`
- `~/.config/hypr/xcloud/**`, `~/.config/hypr/dms/binds-user.lua`
- `~/.bashrc`, `~/.profile`
- `~/.config/environment.d/**`
- `~/docs/**`

## Denylist

Never read contents, copy, or edit:

- `**/service.json`, `*.env`, `*.env.*`
- `~/.ssh/**`, `~/.config/gh/**`, `~/.config/netbird/**`, `~/.config/NetBird/**`
- `~/.config/google-chrome*/**`
- `~/.local/share/opencode/opencode.db*`, `opencode.log`, prompt history, tool output
- DMS-generated files (`~/.config/hypr/dms/*.lua` except `binds-user.lua`,
  `~/.config/kitty/dank-*.conf`, `~/.config/gtk-*/dank-colors.css`,
  `~/.config/dms-theme-sync/**`)

`stat` is allowed on these files; reading or printing contents is not.

## Ownership

Run `chezmoi managed <path>` before editing.

| Ownership | Edit | Apply |
| --- | --- | --- |
| chezmoi-managed | `~/.local/share/chezmoi/dot_...` | `chezmoi apply -- <exact paths>` |
| chezmoi `create_` (e.g. `cli.json`) | live is authoritative; update the source template only for portability | no apply needed |
| unmanaged | live file | none |
| DMS-generated | do not edit | regenerate via DMS |

Never run bare `chezmoi apply` while `chezmoi status` shows unrelated changes.
Apply only the exact paths the pipeline touched.

## Backup and restore

Use the path-preserving backup script:

```sh
~/.config/opencode/skills/optimize/scripts/backup.sh \
  ~/.local/state/optimize/backup-$(date +%Y%m%dT%H%M%S) \
  <touched paths>
```

It writes `live.tar` with paths relative to `$HOME`, `chezmoi-source.tar`, and
a recursive `MANIFEST.sha256`. Verify and restore:

```sh
(cd <backup> && sha256sum -c MANIFEST.sha256)
tar -C "$HOME" -xpf <backup>/live.tar
tar -C ~/.local/share/chezmoi -xpf <backup>/chezmoi-source.tar
chezmoi apply -- <paths>
~/.config/opencode/skills/optimize/scripts/health-check.sh
```

Do not use a flat `cp` layout for nested paths; same-named files collide and the
manifest is not recursive.

## Permission hardening allowlist

The one-time hardening step is `../scripts/harden-perms.sh`. It only changes
these paths and is idempotent. `../scripts/restore-perms.sh` restores the
recorded
pre-change baseline (directories `0775`, files `0664`) for rollback; it loosens
permissions, so use it only when rolling back.

- directories to `0700`: `~/.config/herdr`, `~/.local/state/herdr`,
  `~/.local/state/opencode`, `~/.local/share/opencode`,
  `~/.local/share/opencode/log`, `~/.local/share/opencode/tool-output`
- files to `0600`: `~/.config/herdr/config.toml`,
  `~/.local/state/herdr/agent-detection/status.toml`,
  `~/.local/state/opencode/{prompt-history.jsonl,frecency.jsonl,model.json,session.json}`,
  `~/.local/share/opencode/{memory.jsonl,log/opencode.log}`,
  every regular file directly under `~/.local/share/opencode/tool-output`

Do not recurse, do not follow symlinks, and do not touch `opencode.db*` (already
`0600`).

## Rollback

- New files: remove them individually and re-run the health check.
- Managed changes: restore the source backup and `chezmoi apply -- <paths>`.
- Herdr state: `herdr server stop` only during an idle window; it kills panes.
