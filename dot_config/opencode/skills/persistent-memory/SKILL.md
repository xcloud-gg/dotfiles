---
name: Persistent Memory
description: Use when starting work in a known repository, or when a durable decision, command, or project fact should be remembered across sessions
---

# Persistent memory

Use when prior context would save time: project conventions, decisions,
non-obvious commands, recurring failures, and ownership. Do not use it as a log
of the current session.

When to search memory first is governed by `AGENTS.md`; this skill covers the
mechanics.

## Workflow

1. **Retrieve**: on the `memory` MCP server, `search_nodes` for the project,
   module, or error, then `open_nodes` (optionally `read_graph`) for the hits.
   Ask for a specific entity or relation, not "everything".
2. **Act** on the retrieved context, keeping it subordinate to the repository.
3. **Store or update**: `create_entities` plus `add_observations` for new
   durable facts; `delete_observations` for stale ones (How to store below).
4. **Verify**: re-read the entity you wrote and confirm the observation landed
   as intended.

## What to store

Store facts that are stable and expensive to rediscover:

- Architecture decisions and the reason behind them.
- Build, test, and deploy commands that are not obvious.
- Environment and migration gotchas.
- Known failure modes and their fixes.
- Conventions that differ from the default.
- Ownership and review requirements.

Do not store:

- Secrets, tokens, credentials, or personal data.
- Transient task state, TODO lists, or "currently working on X".
- Facts already obvious from the repository.
- Speculation or unverified claims.

## How to store

Use a small, stable entity model:

- One entity per project, service, module, or recurring problem.
- Observations are short, atomic, and dated when time matters.
- Relations connect entities with a meaningful verb (`depends_on`, `owns`,
  `supersedes`, `caused_by`).
- Update or delete stale observations instead of adding contradictions.

## Hygiene

- Prefer the fewest entities that capture the knowledge.
- Review memory when a decision changes; remove what is no longer true.
- Never let memory override current code, tests, or the user's instruction.
- If the memory server is unavailable, continue without it and mention the gap.

## Verify and report

Re-read the entity you stored, confirm each observation landed, report conflicts
resolved against code, and name any unavailable-server gap you worked around.
