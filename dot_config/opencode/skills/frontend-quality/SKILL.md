---
name: Frontend Quality
description: Build and verify accessible, responsive UI with correct loading, empty, error, and interaction states
---

# Frontend quality

Use for components, pages, forms, routing, and any change that affects what the
user sees or does.

## Implementation

- Reuse existing primitives, tokens, and layout patterns before adding new ones.
- Semantic HTML first: `button`, `a`, `label`, `nav`, `main`, `dialog`. Add ARIA
  only when native semantics cannot express the behavior.
- Cover every state: loading, empty, error, success, disabled, long content, and
  narrow viewport.
- Keep state minimal. Derive what can be derived; do not duplicate server state
  in local state without a reason.
- Handle async correctly: cancel or ignore stale responses, prevent double
  submit, and restore focus after navigation or dialogs.
- Respect keyboard use, focus visibility, contrast, and `prefers-reduced-motion`.

## Verification

Run the project's typecheck, lint, and component tests. Then use the real page:

1. Load it with the Playwright MCP or built-in browser.
2. Check the console for errors and the network for failed requests.
3. Exercise the primary interaction end to end.
4. Check mobile and desktop widths; look for overflow and clipped text.
5. Tab through the flow; confirm focus order and that every control is reachable.
6. Screenshot the result when appearance matters.

## Common defects

- A clickable `div` with no keyboard handling.
- A form that loses input on validation failure.
- A loading state that never clears on error.
- A modal without focus trap or restore.
- Text that overflows at 320 px or with a long translation.
- Color as the only signal of state.
- A list keyed by array index while items reorder.

## Report

State what changed, which states and viewports were checked, and any remaining
accessibility or browser-compatibility risk.
