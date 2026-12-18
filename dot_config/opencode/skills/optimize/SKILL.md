---
name: Optimize Pipeline
description: Use when the operator invokes @optimize or /optimize — run a bounded, reversible, multi-agent optimization pipeline on an explicit home-config scope with advisor PLAN, Jev and deterministic QA gates, refactoring, docs with BEFORE/AFTER diagrams, and a fresh advisor DONE witness.
metadata:
  opencode/autoinvoke: false
---

# Optimize — bounded, reversible improvement pipeline

Load this skill only when the operator invokes `@optimize` or `/optimize`.
It is deliberately hidden from auto-invocation.

## Hard rules

- **Scope is explicit.** Require a scope path or glob. If missing, ask with the
  `question` tool. Never crawl all of `$HOME` because the word "everything" was
  used.
- **Allowlist only.** Default allowlist: `~/.config/opencode`, `~/.config/herdr`,
  `~/.config/kitty/kitty.conf`, `~/.config/hypr/xcloud/**`,
  `~/.config/hypr/dms/binds-user.lua`, `~/.bashrc`, `~/.profile`,
  `~/.config/environment.d` (if present), and `~/docs`. Anything else needs
  operator approval. Canonical list and denylist: `references/scope-safety.md`;
  `scripts/backup.sh` defaults mirror it.
- **Denylist always.** `references/scope-safety.md` is the single source — never
  restate its globs here so they cannot drift. Never read, print, copy, or edit
  service credentials, env files, SSH/gh/netbird/Chrome configs, DMS-generated
  files (except `~/.config/hypr/dms/binds-user.lua`), or the OpenCode database,
  log, prompt history, or tool-output contents. You may stat modes, never
  contents.
- **Chezmoi ownership.** Run `chezmoi managed <path>` first. Managed files are
  edited in `~/.local/share/chezmoi` and applied with
  `chezmoi apply -- <exact paths>`. Never run bare `chezmoi apply` while
  unrelated files are dirty. Unmanaged files are edited live.
- **Back up first.** Run `~/.config/opencode/skills/optimize/scripts/backup.sh <out-dir> <touched paths>` (script paths in this skill are absolute skill-dir paths); it
  preserves relative paths, archives the chezmoi source, and writes a recursive
  `MANIFEST.sha256`.
- **Sanitize handoffs.** Before any reviewer or advisor call, run
  `~/.config/opencode/skills/optimize/scripts/secret-scan.sh <artifact>`. A hit blocks the handoff; redact and
  rescan. Never send raw `.env`, `service.json`, logs, or prompt history.
- **No destructive actions.** No `rm -rf`, `git reset --hard`, force-push,
  service restart during active work, or permission change outside the explicit
  allowlist. Ask before anything irreversible.
- **Secrets stay out of briefs, logs, screenshots, and docs.**

## Workflow

### 0. Preflight (read-only)

```sh
hostname
git -C ~/.local/share/chezmoi status --short
chezmoi managed <scope>
herdr --version; opencode --version
herdr config check
herdr integration status
opencode plugin list
```

Classify each path as live, chezmoi-managed, or DMS-generated. Capture a
baseline in `~/.local/state/optimize/<ts>/baseline.md`. Ask for confirmation if
the scope is wider than the allowlist.

### 1. Parallel discovery

Launch these `subagent` calls together and **end the turn**:

- `explore`: exact wiring and findings with `path:line`.
- `researcher`: current upstream docs for every external API touched.
- `architect`: options, tradeoffs, and a proposed design.
- `devops`: lifecycle, PATH, secrets, rollback, and update path.

Give each the scope manifest, what not to touch, and the deliverable format.
Reject claims that do not cite a path, command, or URL.

### 2. Advisor PLAN (blocking, pre-write)

Load the `advisor` skill. Send the sanitized plan (no secrets, ≤60 lines) to the
auto-routed funded cross-vendor seat selected by `skills/advisor/SKILL.md` §0
(computed from the **live** session vendor — never same-vendor). If the chosen
explicit seat fails at launch, report it as unavailable instead of silently
rerouting. **End the turn immediately.** Adopt only findings you can verify;
reply at most once with evidence if a finding is wrong.

### 3. Backup and bounded implementation

Create the backup with `~/.config/opencode/skills/optimize/scripts/backup.sh` and record the restore command. Apply
the smallest approved change.
For managed files: edit the chezmoi source, then
`chezmoi apply -- <exact paths>`. For unmanaged files: edit live. Never mix in
unrelated edits. If a change needs sudo, use the `pave` flow.

### 4. Gate 1 — deterministic (always)

Run the bundled health check:

```sh
~/.config/opencode/skills/optimize/scripts/health-check.sh --smoke
```

It checks pinned versions, `herdr config check`, the OpenCode/Herdr integration,
plugin load, JSON/TOML syntax, shell syntax, the auto-accept logic tests,
permission modes, the secret scanner, backup denylist exclusions, Jev
availability, and an optional headless Herdr+OpenCode smoke test. It must exit
`0`. Save the exact output as `gate1.log` and hash it in the artifact manifest.

### 5. Gate 2 — independent review (always)

Launch a fresh `reviewer` subagent with the sanitized diff, the Gate 1 log, and
the acceptance criteria. It must use the `code-review` skill and return
`approve`, `approve with nits`, or `request changes`. Save the verdict as
`gate2.md` and hash it. A material edit after review invalidates it; re-run Gate
1 and Gate 2.

### 6. Gate Jev — typed decision (optional, fail-closed)

If `TYPESAFE_API_KEY`, `OPENCODE_API_KEY`, or `OPENROUTER_API_KEY` is set, or a key file exists at
`JEV_ENV_FILE` (default `~/.config/opencode/jev.env`):

```sh
~/.config/opencode/skills/optimize/scripts/jev-gate.sh --state-file <report>
```

It asks Jev a Noul safety question, a Score quality question, and a Choice route.
Pass requires safety < 0.10, quality ≥ 1.5/2, and route `pass`. Missing key,
network error, non-2xx, or parse error prints `JEV_UNAVAILABLE` and exits
non-zero. It is never treated as a pass. Do not install `jev-gateway` on
OpenCode V2; upstream says V2 is out of scope.

### 7. Refactor loop (max 3 rounds)

If Gate 2 requests changes, run `refactorer` on the verified defects, then re-run
Gate 1 and Gate 2. Both gates must pass on the same final artifact. After three
rounds, stop and ask the advisor (`STUCK`, same `sessionID`) instead of looping.

### 8. Docs and diagrams

Ensure `~/docs` exists (`mkdir -p ~/docs`). Launch `docs` with the
`technical-writing` skill. It writes `~/docs/optimize-<scope>-<date>.md` containing:

- a BEFORE and an AFTER ASCII diagram,
- a change table (file, before, after, reason, rollback),
- exact verification commands and results,
- known omissions and N/A checks with reasons.

### 9. Advisor DONE (blocking, fresh session)

Launch a fresh `advisor` call **without** `sessionID`. Provide the verbatim
acceptance criteria, the artifact manifest, Gate 1/2/Jev outputs with exit codes,
and the docs path. **End the turn.** Only claim completion on `PROCEED`. Any
material edit after DONE voids it; repeat the gates and a fresh DONE.

## Quality rules

- Run `frontend-quality` checks only when a rendered UI changed; otherwise record
  `N/A: no rendered UI`.
- Run `performance` checks only when latency, startup, memory, or throughput could
  change; otherwise record `N/A: no measured performance surface`.
- Do not weaken a check to make it pass. Do not delete a failing test.
- Prefer a focused fix over a rewrite. Match local style.
- Report findings as blocker / major / minor / nit, with `path:line`.

## Report

End with: what changed, why, how it was verified, the advisor verdicts adopted or
refuted with evidence, the docs path, and any remaining risk or follow-up.

## Reference docs

- `references/scope-safety.md` — allow/deny lists, ownership, backup/restore,
  permission hardening, rollback.
- `references/qa-rubric.md` — Gate 1/2/Jev rubric, artifacts, witness rules.
- `references/briefs-and-diagrams.md` — subagent, advisor PLAN/DONE, and
  diagram templates.
- `references/jev-adapter.md` — Jev typed-decision gate details.
