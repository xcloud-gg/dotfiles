---
name: Codebase Onboarding
description: Use when building a fast, accurate mental model of an unfamiliar repository before changing it
---

# Codebase onboarding

Use when entering a repository for the first time or before a cross-cutting
change.

## 1. Map the surface

```sh
ls -la
git log --oneline -10
find . -maxdepth 2 -name 'README*' -o -name 'AGENTS.md' -o -name 'CONTRIBUTING*'
```

Read the README, `AGENTS.md`, package manifests, and CI configuration. They tell
you the stack, commands, and conventions faster than reading source.

## 2. Find the skeleton

- Entry points: `main`, `index`, `app`, `server`, CLI commands, route tables.
- Boundaries: packages, modules, services, and their public interfaces.
- Data: schema, migrations, models, and the source of truth.
- Configuration: environment variables, feature flags, defaults.
- Tests: where they live, how they are named, how to run one.

Use `grep` for a distinctive symbol and follow it from definition to callers.
Prefer reading a vertical slice end to end over sampling many files.

## 3. Establish commands

Find and verify:

```sh
# Discover, then verify each one by running it:
jq .scripts package.json 2>/dev/null || make help || just --list
<install-command> <dev-command> <build-command> <typecheck-command> <lint-command> <single-test-command> <full-test-command>
```

Do not invent commands. Check `package.json` scripts, `Makefile`, `justfile`,
`pyproject.toml`, `Cargo.toml`, `go.mod`, or CI.

## 4. Learn the conventions

Look at two or three recent changes in the area you will touch. Match their
naming, error handling, test style, and commit format. Note generated files and
directories that must not be edited.

## 5. Produce a brief

Write a short map for yourself and the user:

- What the system does and its main components.
- How a request or command flows through it.
- Where the change belongs and what it will touch.
- The commands that prove it works.
- Unknowns that need investigation.

Keep it short; update it as you learn. Do not change code until the map is
good enough to predict the blast radius.
