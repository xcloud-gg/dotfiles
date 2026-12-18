---
name: Frontend Quality
description: Use when building or verifying accessible, responsive UI with correct loading, empty, error, and interaction states
---

# Frontend quality

Use for components, pages, forms, routing, and any change that affects what the
user sees or does.

## Implementation

1. Reuse existing primitives, tokens, and layout patterns before adding new
   ones.
2. Semantic HTML first: `button`, `a`, `label`, `nav`, `main`, `dialog`. Add ARIA
   only when native semantics cannot express the behavior.
3. Cover every state: loading, empty, error, success, disabled, long content, and
   narrow viewport.
4. Keep state minimal. Derive what can be derived; do not duplicate server state
   in local state without a reason.
5. Handle async correctly: cancel or ignore stale responses, prevent double
   submit, and restore focus after navigation or dialogs.
6. Respect keyboard use, focus visibility, contrast, and `prefers-reduced-motion`.

## Verification

Run the project's checks — discover them from `package.json` scripts or the
Makefile, e.g. `<package-manager> run typecheck`, `<package-manager> run lint`,
`<package-manager> run test` — then use the real page:

1. Load it through the `browser-verification` skill/backend (`tools.browser.*` in-app or `tools.browse.*` relay; Playwright MCP is the fallback when no browser backend is attached).
2. Check the console for errors and the network for failed requests.
3. Exercise the primary interaction end to end.
4. Check mobile and desktop widths; look for overflow and clipped text.
5. Tab through the flow; confirm focus order and that every control is reachable.
6. Screenshot the result when appearance matters.

## Common defects (cause → correct pattern)

- A clickable `div` with no keyboard handling — focus never reaches it; use
  `button`/`a` with real handlers.
- A form that loses input on validation failure — an uncontrolled re-render
  drops the values; keep field state across the error path.
- A loading state that never clears on error — only the success path resets it;
  clear the loading flag in the error branch too.
- A modal without focus trap or restore — tab escapes and focus lands nowhere;
  trap focus and restore it on close.
- Text that overflows at 320 px or with a long translation — fixed widths or
  single-line truncation; test narrow and long-content states.
- Color as the only signal of state — color-blind users get nothing; pair color
  with an icon or text.
- A list keyed by array index while items reorder — reconciliation matches the
  wrong nodes; key by a stable id.

## Report

State what changed, which states and viewports were checked, and any remaining
accessibility or browser-compatibility risk.
