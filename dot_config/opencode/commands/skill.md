---
description: Create a reusable skill from a workflow we just completed
---

Create a skill for: $ARGUMENTS

Use the `skill-authoring` skill. Base it on the workflow we actually used in
this session, not on a generic template. Include:

- A trigger-focused `description`.
- The numbered workflow with the exact commands.
- Decision criteria and anti-patterns.
- How to verify the result and what to report.

Put it in `~/.config/opencode/skills/<kebab-id>/SKILL.md` unless I ask for a
project skill. Keep it under 100 lines and move long reference material into a
`references/` file. Test that the description would trigger for the right task.
Show me the file before writing if the ID or scope is ambiguous.
