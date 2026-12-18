---
name: Code Migration
description: Use when porting code from a named source version, framework, or language to a target, verifying behavior preservation at each step
---

# Code migration

Use for framework upgrades, API replacements, and language ports. Use
`refactoring` instead when no external API, version, framework, or language
target changes (pure restructuring with no migration axis).

## 1. Define the target

- Source and target versions, or source and target frameworks.
- The compatibility window: must old and new coexist during rollout?
- The behavior that must not change, and the behavior that intentionally does.
- The rollback: revert the commit, keep the old path behind a flag, or redeploy.

Use Context7 for the target's current API and migration guide. Use the
`grep-app` MCP server (see `mcp-usage`) for real migrations in public
repositories when the guide is thin.

## 2. Inventory the surface

Find every usage of the old API:

```sh
rg -n "<old-symbol>|<old-import>|<old-config-key>" --glob '!node_modules'
```

Classify: direct replacement, semantic change, no equivalent, and already
compatible. Count them; a migration with 400 sites needs automation, not hand
edits.

## 3. Build a seam

- Isolate the old API behind one adapter where possible.
- Migrate one vertical slice first and run the full test suite.
- For codemods, write a script and review its diff; do not trust it blindly.
- Keep commits small and grouped by transformation, not by file.

## 4. Handle the hard cases

- Behavior changes: add a test that captures old behavior, then update it
  deliberately.
- Removed APIs: implement the equivalent locally, or choose a supported
  replacement; do not pin an unmaintained version silently.
- Data and config: migrate formats with a reversible script and a backup.
- Deprecations: remove the old path only after all callers move.

## 5. Verify

Run typecheck, lint, and the full relevant suite. Compare behavior on a real
workload, not only unit tests. Search for leftover old usages. Report what
migrated, what is intentionally deferred, and the rollback.
