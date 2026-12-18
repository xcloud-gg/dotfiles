---
name: Security Audit
description: Use when code or config touches auth, input, files, network, secrets, or deployment; audit for injection, access control, secret exposure, and unsafe defaults
---

# Security audit

Use when a change touches authentication, authorization, user input, files,
network calls, secrets, or deployment configuration.

## 1. Scope first

Map the attack surface:

- Entry points: HTTP routes, CLI arguments, file uploads, webhooks, queues.
- Trust boundaries: client/server, tenant/tenant, service/service, admin/user.
- Sensitive assets: credentials, tokens, PII, payment data, internal APIs.
- Privileged operations: file writes, shell execution, database writes, deploys.

## 2. Checklist

**Injection**

- SQL/NoSQL: parameterized queries, never string concatenation.
- Commands: avoid shell; if required, pass an argument array and validate input.
- Templates and HTML: contextual escaping; no raw user HTML.
- Deserialization: avoid untrusted native deserialization; validate shape.

**Access control**

- Every object access checks ownership or tenant, not only authentication.
- Roles are checked server-side; UI hiding is not authorization.
- Admin routes are separately protected and audited.
- Batch and export endpoints do not leak records outside the caller's scope.

**Input and files**

- Validate type, size, range, and encoding at the boundary.
- Canonicalize paths and reject traversal (`..`, absolute paths, symlinks).
- Restrict upload content types and store outside the web root.
- For SSRF, allowlist destinations and block link-local and metadata addresses.

**Secrets**

- No credentials in source, tests, logs, error messages, or client bundles.
- Use environment or a secret manager; rotate anything exposed.
- Redact sensitive fields in logs and traces.

**Session and crypto**

- Tokens are random, scoped, expiring, and stored safely.
- Cookies use `HttpOnly`, `Secure`, and an appropriate `SameSite`.
- Password hashing uses a current memory-hard algorithm.
- Do not invent cryptography.

**Configuration**

- No default credentials, debug mode, or permissive CORS in production.
- Security headers and TLS are enforced.
- Dependencies are current and free of known critical advisories — check with
  the ecosystem tool, e.g. `npm audit --production`, `osv-scanner -r .`, or
  `govulncheck ./...`.

## 3. Report

For each finding: severity, `path:line`, attack path, impact, remediation.
Separate confirmed issues from patterns that need validation. End with the top
three fixes. If an area is sound, say so in one line.
