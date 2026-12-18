---
name: DevOps and Deployment
description: Use when changing CI pipelines, Dockerfiles, deployment config, or infrastructure — reproducible builds, health checks, secrets, and rollback plans
---

# DevOps and deployment

Use for pipelines, Dockerfiles, manifests, infrastructure as code, and release
configuration.

## Workflow

1. **Assess**: environment, blast radius, current state, secrets path, and the
   rollback plan (see Before changing anything).
2. **Change**: the smallest declarative edit that matches existing patterns.
3. **Validate**: build/render/validate/dry-run locally (Verification below).
4. **Deploy or roll back**: only with explicit approval; rollback first if the
   change is wrong.
5. **Report**: what changed, what was not tested live, and the rollback state.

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

Build or render locally, then validate without applying:
`docker build -t <image> .`, `<iac> validate` (e.g. `terraform validate`),
`kubectl apply --dry-run=server -f <manifest>`, and the pipeline's own commands.
Run them locally where possible. State clearly what was not tested against a
live environment.

Production deploys, credential rotation, and infrastructure deletion stay behind
the approval gate in `AGENTS.md`; the devops specifics above are the additions.
