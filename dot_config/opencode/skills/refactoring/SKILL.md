---
name: Refactoring
description: Use when restructuring code in small behavior-preserving steps, with a test safety net and verification after each step
---

# Refactoring

Use when the structure is the problem: duplication, coupling, long functions,
poor names, or code that is hard to test.

## Contract

A refactor changes structure, not behavior. Do not mix it with feature work or
bug fixes. If you find a bug, record it and finish the refactor first.

## Before you start

1. Establish a safety net. Find existing tests that cover the area. If coverage
   is thin, add characterization tests that pin current behavior, including
   quirks you intend to preserve.
2. Write the target design in one paragraph: what moves, what disappears, what
   the new boundaries are, and why it is better.
3. List the steps. Each step should be independently verifiable and reversible.

## Execute the loop

1. Baseline: safety net green before the first edit.
2. Target design written (Before you start, step 2).
3. Step list agreed (step 3).
4. Per step: make the change, run its narrowest check, commit or revert.
5. Final: relevant suite plus a broader check; then Finish.

## Safe transformations

- Extract function or module along a real seam, not an arbitrary line count.
- Rename to match domain language; update all references in one step.
- Inline a needless abstraction before introducing a new one.
- Move code to the layer that owns the data.
- Replace a boolean parameter with a named option or separate function.
- Consolidate duplicated logic only when the copies are truly the same concept.

## Rules

- Keep the build green after every step. Run the narrowest check that proves it.
- Preserve public APIs, serialization, error messages, and ordering unless the
  task explicitly allows a change.
- Do not leave compatibility shims or dead code without a stated reason.
- Do not reformat unrelated files; it hides the real diff.

## Finish

Run the relevant suite and a broader check. Summarize the steps, the final
structure, and any behavior you intentionally preserved. If a step could not be
verified, say so before declaring the refactor complete.
