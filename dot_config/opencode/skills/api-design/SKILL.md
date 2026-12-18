---
name: API Design
description: Use when designing or reviewing HTTP, RPC, or library interfaces — endpoints, request and response shapes, versioning, error contracts, or compatibility
---

# API design

Use when adding or changing a public interface: HTTP endpoints, RPC methods,
GraphQL schema, SDK surface, or a shared library.

## 1. Start from the contract

Define, before implementation:

- Who calls it, and what they are trying to accomplish.
- The resource or operation name, in the domain's language.
- Inputs: required vs optional, types, ranges, defaults, and validation.
- Outputs: shape, pagination, ordering, and nullability.
- Errors: status or code, message, and what the caller should do.
- Idempotency, retries, and rate limits.
- Authorization: who may call it and on which objects.

## 2. HTTP conventions

- Nouns for resources, verbs for actions that are not CRUD.
- Use method semantics correctly: `GET` safe, `PUT` idempotent, `DELETE`
  idempotent, `POST` for creation or non-idempotent actions.
- Return the right status: `201` with `Location`, `204` for empty success, `400`
  for malformed input, `401` unauthenticated, `403` unauthorized, `404` absent,
  `409` conflict, `422` semantic validation, `429` rate limited.
- Paginate collections with a stable cursor when data can change.
- Version or evolve without breaking existing clients.

## 3. Compatibility

- Adding an optional field is safe; removing or renaming is breaking.
- Do not change the meaning of an existing field or default — clients silently
  break on a repurposed field.
- Deprecate with a timeline and a migration path.
- Keep error codes stable; clients branch on them.

## 4. Library APIs

- Prefer a small surface with obvious names.
- Make invalid states hard to construct.
- Accept the narrowest useful input and return the most useful output.
- Document ownership, lifetime, and thread/async safety.
- Fail loudly at the boundary; do not return sentinel values for errors —
  sentinels make callers misread failures as data.

## 5. Review questions

Can a caller use this without reading the implementation? Is the failure mode
obvious? Can it be retried safely? Does it leak internal structure? Is there a
migration path for existing clients?

## Verify and report

Check status codes and error shapes against the implementation, exercise a
representative caller end to end, and report the contract diff plus a
compatibility verdict (safe / breaking / needs migration path).
