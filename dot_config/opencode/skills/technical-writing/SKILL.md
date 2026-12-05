---
name: Technical Writing
description: Use when writing or updating a README, guide, API reference, ADR, changelog, or error message that must match verified behavior
---

# Technical writing

Use for READMEs, setup guides, API references, runbooks, ADRs, and release notes.

## Before writing

- Identify the reader and the job they need to do.
- Read the implementation, tests, and existing docs. Document verified behavior,
  not intent.
- Choose the form: tutorial (learn), how-to (do), reference (look up), or
  explanation (understand). Do not mix all four in one page.

## Structure

1. Lead with the outcome: what this is and why the reader cares.
2. Give the shortest working example or command first.
3. Then the details, in the order the reader will need them.
4. End with troubleshooting, limits, and links.

## Style

- Use the project's existing tone and terminology.
- Prefer active voice and concrete verbs.
- One idea per paragraph; short sentences.
- Use consistent names for commands, flags, files, and concepts.
- Explain the why before the how when the step is non-obvious.
- Mark placeholders clearly: `<your-token>`, not `your-token`.

## Accuracy

- Run every command and code sample you publish.
- Check flags, defaults, and environment variables against the source.
- Use relative links; verify they resolve.
- State version requirements and platform limits.
- Mark planned or experimental behavior explicitly.

## Maintenance

Remove stale text instead of layering new text on top. If a section no longer
applies, delete it. Keep changelogs user-facing: describe the effect, not the
commit.
