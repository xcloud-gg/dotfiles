// Pure decision logic for the session-scoped auto-accept toggle.
// Kept dependency-free so Node can unit-test it without the OpenCode runtime.

export function requestKey(event) {
  return `${event?.sessionID ?? ""}/${event?.id ?? ""}`;
}

export function rootFor(rootOf, sessionID) {
  if (typeof rootOf === "function") return rootOf(sessionID);
  if (typeof rootOf === "string") return rootOf;
  return undefined;
}

export function isEligible({ auto, enabledRoot, rootOf, event }) {
  if (!auto) return false;
  if (!enabledRoot) return false;
  if (event?.metadata?.required === true) return false;
  if (!event?.sessionID || !event?.id) return false;
  return rootFor(rootOf, event.sessionID) === enabledRoot;
}

export function shouldAutoReply({ auto, enabledRoot, rootOf, event, attempted }) {
  if (!isEligible({ auto, enabledRoot, rootOf, event })) return false;
  return !(attempted instanceof Set && attempted.has(requestKey(event)));
}

// The attempted set is permanent for the TUI process. A permission.replied
// event does not clear it, so a duplicate or replayed permission.asked cannot
// trigger a second reply.
export async function handlePermissionAsked({ auto, enabledRoot, rootOf, event, attempted, reply, onError }) {
  if (!shouldAutoReply({ auto, enabledRoot, rootOf, event, attempted })) return false;
  const key = requestKey(event);
  attempted.add(key);
  if (!isEligible({ auto, enabledRoot, rootOf, event })) {
    attempted.delete(key);
    return false;
  }
  try {
    await reply(event);
    return true;
  } catch {
    if (typeof onError === "function") onError(event);
    return false;
  }
}
