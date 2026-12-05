---
description: Audit code or configuration for security vulnerabilities
agent: security
subagent: true
---

Perform a security audit of: $ARGUMENTS

If no target is given, audit the current changes and the trust boundaries they
touch. Focus on exploitable issues and unsafe defaults. For each finding give
severity, `path:line`, attack path, impact, and remediation. End with the top
three fixes.
