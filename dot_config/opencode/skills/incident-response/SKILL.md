---
name: Incident Response
description: Use when triaging production failures, stabilizing service, finding the cause, or writing a blameless postmortem
---

# Incident response

Use when a production system is failing, degraded, or returning errors.

## 1. Stabilize first

Stop the bleeding before root-causing:

- Roll back the most recent deploy or flag if the timing correlates.
- Shed load, disable a failing dependency, or fail over if the runbook says so.
- Preserve evidence: capture logs, metrics, traces, and the current config before
  restarting or deleting anything.

Announce what you are doing and who is coordinating. Avoid two people making
conflicting changes.

## 2. Assess

- Scope: which users, regions, endpoints, and data are affected?
- Severity: total outage, degraded, or cosmetic?
- Trend: getting worse, stable, or recovering?
- Data risk: is data being lost or corrupted? Stop writes if so.

## 3. Diagnose

Use the timeline: what changed immediately before the first symptom? Check
deploys, config changes, dependency status, certificate expiry, capacity, and
traffic. Compare a failing instance with a healthy one. Follow the request path
and find the first component that is wrong. Once the service is stable, hand
root-causing to the `debugging` skill's locate/hypothesize flow.

## 4. Mitigate

Apply the smallest change that restores service. Prefer rollback over a forward
fix under pressure. Verify recovery with the same signal that detected the
failure, then watch for recurrence.

## 5. Follow up

Write a blameless postmortem:

- Timeline with timestamps and decisions.
- Impact in user and business terms.
- Root cause and contributing factors.
- What went well and what slowed detection or recovery.
- Action items with owners and dates: prevent, detect, mitigate.

Do not stop at "human error." Ask which system allowed the error to become an
incident.
