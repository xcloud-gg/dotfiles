---
name: Database Work
description: Use when changing schemas, writing migrations, tuning slow queries, or analyzing data — columns, backfills, indexes, rollbacks, and production safety
---

# Database work

Use for schema changes, migrations, query tuning, and data analysis.

## Before touching a database

Identify the environment and engine first. Never run a destructive statement
against a database you cannot name. For production, prefer a read replica or a
transaction you can roll back.

## Schema and migrations

- Read the existing schema, migrations, ORM models, and query patterns.
- Make migrations forward-only and reversible where the tool supports it.
- Plan for existing rows: backfill before adding a `NOT NULL` constraint; add
  defaults deliberately; validate constraints after the backfill.
- Separate destructive steps (drop, rename, narrow type) from the deploy that
  stops using the old shape.
- Avoid long locks on large tables. Use concurrent index creation where the
  engine supports it.
- Test the migration on a copy that resembles production in size and shape.

## Query tuning

```sh
EXPLAIN ANALYZE <query>;
```

Look for sequential scans on large tables, missing or unused indexes, bad join
order, excessive rows, and repeated calls (N+1). Add an index only for a real
access pattern; every index costs writes and space.

## Writes

- Use transactions for multi-step invariants.
- Make retryable writes idempotent with a natural key or idempotency key.
- Check the isolation level before assuming read consistency.
- Handle unique-constraint races explicitly.

## Analysis

State the question and the grain of the data. Validate row counts and totals
before concluding. Show the query and the result; never fabricate numbers. Call
out selection bias, missing rows, and timezone assumptions.

## Report

The change or query, verification performed, expected performance impact, and
rollback steps.
