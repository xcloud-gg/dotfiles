---
description: Run the project's verification suite and report exact results
---

Verify the current work: $ARGUMENTS

Detect the project's real commands from `package.json`, `Makefile`, `justfile`,
`pyproject.toml`, `Cargo.toml`, `go.mod`, CI configuration, or `AGENTS.md`. Load
the `verification` skill (`skill({ id: "verification" })`) and follow it for what
to run and in what order, narrowest meaningful checks first.

Report each command and its result. Do not modify code to make a check pass. If
something cannot run, say why and what remains unverified.
