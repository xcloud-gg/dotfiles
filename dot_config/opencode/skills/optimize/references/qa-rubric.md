# QA rubric

## Gate 1 — deterministic (always)

Run `scripts/health-check.sh --smoke`. It must exit `0` and print a machine-
readable summary. It checks:

1. `herdr --version`, `opencode --version`, and the Herdr integration version.
2. `herdr config check` and `herdr integration status`.
3. `opencode plugin list` contains `herdr-opencode` and `herdr.opencode`.
4. `python3 -m json.tool` on `cli.json` and the chezmoi source template.
5. `bash -n` on every changed shell script.
6. `node --test` on the auto-accept logic tests.
7. Permission modes for the hardening allowlist.
8. `cli.json` `session.permissions == "prompt"` and OpenCode attention off
   (Herdr owns alerts).
9. Optional headless Herdr+OpenCode smoke test: start a named session, create a
   workspace, start OpenCode, assert `agent_session.source == "herdr:opencode"`
   and `screen_detection_skipped == true`, then clean up the session.

Any failure is a hard fail. Save the exact output as `gate1.log` in the review
directory, run the scoped project's verify script if it has one (chezmoi scope:
`~/.local/share/chezmoi/tests/verify.sh`) and save `verify.log`, then hash both
in the artifact manifest. A witness must be able to audit the raw outputs, not
just a summary.

## Gate 2 — independent review (always)

Before the handoff, run `scripts/secret-scan.sh <artifact>` on the exact diff,
manifest, and Gate 1 log. A hit blocks the handoff; redact and rescan. Never send
raw `.env`, `service.json`, prompt history, or full logs.

Launch a fresh `reviewer` subagent with:

- the sanitized exact diff or file list,
- the Gate 1 command and output,
- the acceptance criteria,
- the `code-review` skill.

The reviewer returns `approve`, `approve with nits`, or `request changes` with
severity-ranked findings. Save the verdict as `gate2.md` in the review directory
and hash it in the manifest. `request changes` blocks completion. Re-run both
gates after any material edit; stale reviews do not count.

## Gate Jev — optional typed decision

Relative script paths in this file resolve against the optimize skill
directory (`~/.config/opencode/skills/optimize/`); absolute paths are used
where a command is quoted for copy-paste.

Run `~/.config/opencode/skills/optimize/scripts/jev-gate.sh --state-file <report>` only when a key exists
(`TYPESAFE_API_KEY`, `OPENCODE_API_KEY`, `OPENROUTER_API_KEY`, or a
`JEV_ENV_FILE` key file). It is
never a substitute for Gate 1 or Gate 2. It rejects non-finite or out-of-range
answers (`safety` outside 0..1, `quality` outside 0..2, unknown `route`) as
`JEV_UNAVAILABLE`. `JEV_UNAVAILABLE` is non-passing and non-blocking unless
`--require-jev` was requested.

## Refactor loop

1. Fix only verified findings.
2. Re-run Gate 1.
3. Re-run Gate 2 on the new artifact.
4. Repeat, at most three rounds.
5. After three rounds, stop and ask the advisor with `STUCK` on the `planThread`,
   or halt and report the remaining defect.

Both available gates must pass on the **same** final artifact. A passing
happy-path check does not refute a missing invariant; reproduce the disputed
point with a command or a primary source.

## N/A rules

- `frontend-quality`: N/A when no rendered UI changed. Record
  `N/A: no rendered UI`.
- `performance`: N/A when the change cannot affect latency, startup, memory, or
  throughput. Record `N/A: no measured performance surface`.
- Never mark a check N/A to hide a failure. State the reason.

## Completion criteria

- Gate 1 exit `0`.
- Gate 2 `approve` or only refuted nits.
- Gate Jev pass, or `JEV_UNAVAILABLE` recorded.
- Docs written with BEFORE/AFTER diagrams and verified commands.
- Fresh advisor DONE returns `PROCEED`.
- No post-DONE material edits.
