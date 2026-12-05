---
name: DevOps and Deployment
description: Use when changing CI pipelines, Dockerfiles, deployment config, or infrastructure — reproducible builds, health checks, secrets, and rollback plans
---

# DevOps and deployment

Use for pipelines, Dockerfiles, manifests, infrastructure as code, and release
configuration.

## Before changing anything

- Identify the environment, blast radius, and current state.
- Read the existing pipeline, image, manifests, and IaC. Match their patterns.
- Confirm how secrets are supplied. Never put a secret in an image, a manifest,
  a log, or the repository.
- Write down the rollback before you write the change.

## Containers

- Pin base image versions; prefer a minimal, maintained image.
- Use multi-stage builds and do not ship build tools or source maps you do not
  need.
- Run as a non-root user with a read-only filesystem where possible.
- Add a health check and handle `SIGTERM` for graceful shutdown.
- Keep layers cache-friendly: dependencies before source.

## CI

- Fail fast, but keep logs useful. Print the failing command and relevant context.
- Cache dependencies and build outputs with a correct key.
- Pin action and tool versions. Do not run untrusted scripts with secrets.
- Run the same commands locally that CI runs.
- Separate build, test, and deploy; require the first two before the third.

## Infrastructure as code

- Keep changes declarative and idempotent.
- Review the plan or diff before applying.
- Use workspaces or separate state per environment.
- Protect state and lock it during apply.
- Make the change reversible: keep the previous version deployable.

## Verification

Build the image or render the manifests. Run the tool's validate or dry-run.
Run the pipeline's commands locally where possible. State clearly what was not
tested against a live environment.

Never deploy to production, rotate credentials, or delete infrastructure without
explicit approval.
