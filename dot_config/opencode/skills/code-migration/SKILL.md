---
name: Code Migration
description: Port code between library versions, frameworks, or languages while preserving behavior and verifying each step
---

# Code migration

Use for framework upgrades, API replacements, language ports, and large-scale
mechanical changes.

## 1. Define the target

- Source and target versions, or source and target frameworks.
- The compatibility window: must old and new coexist during rollout?
- The behavior that must not change, and the behavior that intentionally does.
- The rollback: revert the commit, keep the old path behind a flag, or redeploy.

Use Context7 for the target's current API and migration guide. Use Grep for real
migrations in public repositories when the guide is thin.

## 2. Inventory the surface

Find every usage of the old API:

```sh
rg -n "oldSymbol|oldImport|oldConfigKey" --glob '!node_modules'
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
