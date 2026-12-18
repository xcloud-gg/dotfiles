---
name: Debugging
description: Use when software fails, misbehaves, or fails intermittently and a reproduced root-cause fix is required
---

# Debugging

Use when something fails, behaves unexpectedly, or only fails sometimes.
Production outages: stabilize first per `incident-response`, then debug the
cause here.

## 1. Reproduce

Get the exact failing command, input, environment, and output. A bug you cannot
reproduce is a bug you cannot verify a fix for.

```sh
# capture the failure verbatim into a unique, access-controlled path
log="$(mktemp /tmp/repro.XXXXXX.log)"   # mktemp: unique name, 0600 mode
<command> 2>&1 | tee "$log"
```

Redact secrets, tokens, and environment data before sharing or retaining the
log; never commit it.

**If it does not reproduce:** preserve artifacts (logs, core dumps, environment
snapshot), run repeated or stress passes, mine historical logs, bisect versions,
and add targeted instrumentation for the next occurrence. Do not declare a fix
without a reproduction or a falsified hypothesis.

Reduce the reproduction: remove inputs, config, and steps until only the
essential failure remains. Keep the smallest failing case.

## 2. Locate

Narrow the search space before reading code:

- `git log --oneline -20 -- <path>` and `git bisect` for regressions.
- `git diff` for uncommitted changes.
- Logs, stack traces, and error codes: find the first frame in project code.
- Configuration and environment differences between working and failing setups.
- Dependency versions (`package-lock.json`, lockfiles, `pip freeze`).

Then trace the data and control flow from the entry point to the failure. At each
step ask: what do I expect here, and what is actually true? Instrument the
cheapest point that distinguishes the two.

## 3. Hypothesize and falsify

Write the hypothesis as a concrete claim: "X is null because Y runs before Z."
Choose the observation that would prove it false. Do not keep adding changes
until the symptom disappears; that hides the cause.

Common causes worth checking early:

- Uninitialized or stale state, cache, or singleton.
- Wrong ordering: async not awaited, event before listener, migration before code.
- Boundary mismatch: timezone, encoding, units, inclusive/exclusive ranges.
- Environment: missing variable, different version, permissions, path.
- Concurrency: shared mutable state, non-atomic read-modify-write.

## 4. Fix

Fix the cause at the right layer. Add a regression test that fails before the fix
and passes after it. Check whether the same cause exists elsewhere.

Do not:

- Catch and ignore the error.
- Add a retry or sleep to mask a race.
- Disable a check or widen a type to silence the symptom.

## 5. Verify

Run the original reproduction, the regression test, and the relevant suite.
Report: reproduction, root cause, fix, verification, and related risk.
