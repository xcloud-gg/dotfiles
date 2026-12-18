---
name: Test-Driven Development
description: "Use when implementing a feature or fix test-first: failing tests, smallest passing change, then refactor with confidence"
---

# Test-driven development

Use for new behavior, bug fixes, and any change where correctness matters more
than speed.

## Cycle

1. **Red.** Write one test for the next small behavior. Run it. It must fail for
   the expected reason, not because of a typo or missing import.
2. **Green.** Write the smallest production change that passes. Do not add
   unrequested behavior.
3. **Refactor.** Improve names and structure with the test green. Re-run after
   each step.

Repeat in slices of minutes, not hours.

## Good tests

- Test observable behavior, not private implementation details.
- One reason to fail per test. Name it after the behavior.
- Cover the happy path, boundaries, invalid input, and the failure path.
- Prefer real dependencies. Mock only at process, network, clock, or filesystem
  boundaries, and assert on what the code did to the boundary.
- Make setup minimal and explicit. A test that needs ten fixtures is usually
  testing too much.
- Keep tests deterministic and independent of order.

## Anti-patterns

- Asserting only that no exception was thrown. The suite stays green while the
  output is wrong.
- Snapshot tests for logic that should have explicit assertions. Snapshots drift
  and bless regressions silently.
- Sleeping instead of waiting for a condition. Flaky, slow tests that hide races.
- Sharing mutable state between tests. Order-dependent failures and false
  confidence.
- Testing a mock's configuration instead of the code's behavior. Green tests
  that prove nothing about production code.
- Weakening an assertion to make a failing test pass. Deletes the only signal
  the bug exists.

## Verification

Select checks and report honestly per the `verification` skill. Tier command
placeholders: narrowest `<narrowest-test-command>`, package
`<package-suite-command>`, full `<full-suite-command>`. Report the exact
commands and results. If a test reveals a product bug, report it; do not encode
the bug as expected behavior.
