---
name: Test-Driven Development
description: Write failing tests first, implement the smallest passing change, then refactor with confidence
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

- Asserting only that no exception was thrown.
- Snapshot tests for logic that should have explicit assertions.
- Sleeping instead of waiting for a condition.
- Sharing mutable state between tests.
- Testing a mock's configuration instead of the code's behavior.
- Weakening an assertion to make a failing test pass.

## Verification

Run the narrowest test while iterating, then the package suite, then the full
suite before declaring done. Report the exact commands and results. If a test
reveals a product bug, report it; do not encode the bug as expected behavior.
