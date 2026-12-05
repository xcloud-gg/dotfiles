---
name: Skill Authoring
description: Create and maintain OpenCode skills with clear trigger descriptions, focused workflows, and supporting files
---

# Skill authoring

Use when adding, editing, or debugging a skill.

## Layout

```text
~/.config/opencode/skills/<skill-id>/SKILL.md
~/.config/opencode/skills/<skill-id>/references/*.md
~/.config/opencode/skills/<skill-id>/scripts/*
```

The directory name is the skill ID and must be lowercase kebab-case. A flat
`<skill-id>.md` also works but gets no supporting-file sample. Project skills
live in `.opencode/skills/` and override global ones with the same ID.

## Frontmatter

```yaml
---
name: Human Readable Name
description: When to use this skill, in one concrete sentence
---
```

- The description is what the model sees before loading. Write it as a trigger,
  not a summary: name the task, the artifacts, and the outcome.
- Keep one skill to one job. Split a skill that needs two different workflows.
- Use `metadata.opencode/autoinvoke: false` for skills that should only be loaded
  explicitly by ID.

## Body

- Start with when to use it, then the workflow in numbered steps.
- Put decision criteria and checklists in the body; put long reference material
  in `references/` and link it by relative path.
- Include the exact commands the agent should run, with placeholders marked.
- State what not to do and why; anti-patterns prevent more mistakes than
  positive instructions alone.
- End with how to verify and what to report.

## Quality bar

- Every claim must be true for the current project and tools.
- No secrets, credentials, or environment-specific paths that will not exist.
- No duplicated instructions that belong in `AGENTS.md`.
- Keep it readable in a few minutes; move detail to supporting files.

## Test

1. Ask for a task that should trigger the skill and confirm it loads.
2. Ask for an unrelated task and confirm it does not.
3. Follow the workflow on a real change and fix any step that is vague or wrong.
