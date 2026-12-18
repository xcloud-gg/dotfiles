---
name: Code Review
description: Use when reviewing a working-tree diff, commit range, or pull request, producing severity-ranked findings and a verdict
---

# Code review

Use for any review request: a working-tree diff, a commit range, or a pull
request.

## 1. Get the right scope

```sh
git status --short
git diff --stat
git diff                 # unstaged
git diff --cached        # staged
git log --oneline <base-branch>..HEAD
git diff <base-branch>...HEAD     # full PR diff
```

Derive `<base-branch>` from the PR target branch or the repository default
branch.

Read the changed files in full, not only the hunks. Then read callers, tests,
types, and configuration that constrain the change. A diff that looks correct in
isolation often breaks a caller.

## 2. What to check, in order

1. **Correctness.** Wrong logic, bad assumptions, edge cases, empty/null input,
   off-by-one, async ordering, error propagation, resource cleanup.
2. **Regressions.** Existing callers, public contracts, serialization, database
   schema, config defaults, feature flags, backwards compatibility.
3. **Concurrency and state.** Shared mutable state, races, retries, idempotency,
   partial failure, transaction boundaries.
4. **Security.** Injection, authorization, tenant isolation, path traversal,
   SSRF, unsafe deserialization, secret exposure, unsafe defaults.
5. **Tests.** New behavior covered, failure path covered, assertions meaningful,
   no sleeps or order dependence.
6. **Maintainability.** Unnecessary abstraction, duplication, naming, dead code,
   inconsistency with local style.

## 3. How to report

For each finding:

```
[severity] path:line — one-sentence defect
Why: the concrete failure scenario
Fix: the smallest correct change
```

Severity: `blocker` (must fix before merge), `major` (should fix), `minor`
(nice to fix), `nit` (preference, clearly labeled).

Rules:

- Do not report style preferences as defects.
- Do not ask for a rewrite when a focused fix works.
- If you are unsure, state the evidence that would settle it instead of guessing.
- If you find nothing substantive, say so plainly.

## 4. Verdict

End with one of: **approve**, **approve with nits**, or **request changes**,
plus the single most important reason.
