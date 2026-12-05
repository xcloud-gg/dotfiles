---
name: Verification
description: Decide what to run and how to prove a change works before claiming it is done
---

# Verification

Use before declaring any change complete.

## Choose the narrowest meaningful check

Work outward:

1. The specific test for the changed behavior.
2. The package or module test suite.
3. Typecheck and lint for the touched language.
4. Build or bundle.
5. Integration or end-to-end tests for the affected path.
6. A manual smoke test for behavior tests cannot see.

Do not run the entire monorepo suite for a one-line change unless the project
requires it. Do not skip the check that would actually catch the bug.

## Know the project's commands

Find them from `package.json`, `Makefile`, `justfile`, `pyproject.toml`,
`Cargo.toml`, `go.mod`, CI configuration, or `AGENTS.md`. Use the project's
commands, not invented ones. If a command is missing, say so.

## What "verified" means

- You ran the command, not just read it.
- The result is from the current code, not a stale build.
- The failure path was exercised, not only the happy path.
- For UI, the real page was loaded and the interaction performed.
- For a bug fix, the reproduction now passes and a regression test exists.

## Report honestly

State:

- Commands run and their results.
- What was not run and why.
- Any flaky or environment-dependent result.
- Residual risk and the check that would reduce it.

Never say "should work" when you mean "I did not run it."
