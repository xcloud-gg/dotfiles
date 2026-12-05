---
description: Review and update dependencies safely
---

Review dependencies for: $ARGUMENTS

If no scope is given, audit the project's direct dependencies. Identify outdated,
unmaintained, duplicated, or vulnerable packages. Check the changelog and
migration notes before proposing an upgrade. Group updates by risk, prefer
patch and minor updates first, and run the full relevant test suite after each
group. Do not remove a dependency without checking every usage. Report what
changed, what was deferred, and why.
