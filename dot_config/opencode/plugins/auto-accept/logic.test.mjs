import test from "node:test";
import assert from "node:assert/strict";
import { handlePermissionAsked, isEligible, requestKey, shouldAutoReply } from "./logic.mjs";

const event = (id, sessionID = "ses_a", required = false) => ({
  id,
  sessionID,
  metadata: { required },
});

test("disabled never replies", () => {
  assert.equal(shouldAutoReply({ auto: false, enabledRoot: "ses_a", rootOf: "ses_a", event: event("p1"), attempted: new Set() }), false);
});

test("required permissions are never auto-approved", () => {
  assert.equal(shouldAutoReply({ auto: true, enabledRoot: "ses_a", rootOf: "ses_a", event: event("p1", "ses_a", true), attempted: new Set() }), false);
});

test("a different session root is never approved", () => {
  assert.equal(shouldAutoReply({ auto: true, enabledRoot: "ses_a", rootOf: (id) => (id === "ses_a" ? "ses_a" : "ses_b"), event: event("p1", "ses_b"), attempted: new Set() }), false);
});

test("child sessions under the enabled root are eligible", () => {
  assert.equal(isEligible({ auto: true, enabledRoot: "ses_root", rootOf: () => "ses_root", event: event("p1", "ses_child") }), true);
});

test("a duplicate attempted request is not sent twice", () => {
  const e = event("p1");
  const attempted = new Set([requestKey(e)]);
  assert.equal(shouldAutoReply({ auto: true, enabledRoot: "ses_a", rootOf: "ses_a", event: e, attempted }), false);
});

test("a fresh eligible request is approved", () => {
  const e = event("p1");
  assert.equal(shouldAutoReply({ auto: true, enabledRoot: "ses_a", rootOf: "ses_a", event: e, attempted: new Set() }), true);
});

test("each missing id is not eligible", () => {
  assert.equal(isEligible({ auto: true, enabledRoot: "ses_a", rootOf: "ses_a", event: { id: "", sessionID: "ses_a" } }), false);
  assert.equal(isEligible({ auto: true, enabledRoot: "ses_a", rootOf: "ses_a", event: { id: "p1", sessionID: "" } }), false);
});

test("a rejected reply is not retried even after permission.replied", async () => {
  const e = event("p1");
  const attempted = new Set();
  let calls = 0;
  let errors = 0;
  const args = {
    auto: true,
    enabledRoot: "ses_a",
    rootOf: "ses_a",
    event: e,
    attempted,
    reply: async () => {
      calls += 1;
      throw new Error("not found");
    },
    onError: () => {
      errors += 1;
    },
  };
  assert.equal(await handlePermissionAsked(args), false);
  assert.equal(await handlePermissionAsked(args), false);
  // permission.replied does not clear `attempted`.
  assert.equal(await handlePermissionAsked(args), false);
  assert.equal(calls, 1);
  assert.equal(errors, 1);
});

test("a successful reply stays attempted for the TUI process", async () => {
  const e = event("p1");
  const attempted = new Set();
  let calls = 0;
  const args = {
    auto: true,
    enabledRoot: "ses_a",
    rootOf: "ses_a",
    event: e,
    attempted,
    reply: async () => {
      calls += 1;
    },
  };
  assert.equal(await handlePermissionAsked(args), true);
  assert.equal(calls, 1);
  assert.equal(attempted.has(requestKey(e)), true);
  // A duplicate event after permission.replied stays ineligible.
  assert.equal(await handlePermissionAsked(args), false);
  assert.equal(calls, 1);
});
