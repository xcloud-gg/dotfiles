---
name: Skill Authoring
description: Use when adding, editing, or debugging an OpenCode skill under ~/.config/opencode/skills/<skill-id>/, so it triggers on matching tasks and stays out of unrelated ones
---

# Skill authoring

Use when adding, editing, or debugging a skill.

## Authoring workflow

1. Lay out `<skill-id>/SKILL.md` (plus `references/` and `scripts/` only when
   detail needs them).
2. Write frontmatter: name + trigger-form description; add the hidden-skill
   metadata block only for explicitly-invoked skills.
3. Write the body: when-to-use, numbered workflow, decision criteria,
   anti-patterns with reasons, and a verify/report ending.
4. Check the quality bar below.
5. Run the trigger tests below; fix any step that is vague or wrong.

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
description: Use when <task>, producing <artifacts>, so <outcome> — one concrete sentence
---
```

- The description is what the model sees before loading. Write it as a trigger,
  not a summary: name the task, the artifacts, and the outcome.
- Keep one skill to one job. Split a skill that needs two different workflows.
- The directory name sets the V2 skill ID (lowercase kebab-case); `name` is the
  display label. Keep relative references relative to the skill directory.
- For skills that should only be loaded explicitly by ID, use the nested
  metadata form observed in `optimize/SKILL.md`, `progress/SKILL.md` and
  `debian-hyprland-build/SKILL.md`:

  ```yaml
  metadata:
    opencode/autoinvoke: false
  ```

  The key sits ONE level under `metadata:` — do not nest again as
  `metadata.opencode.autoinvoke` (the v2 loader reads the single-level dotted
  key `metadata["opencode/autoinvoke"]`; a deeper nest is silently lost, and
  the one-line shorthand `metadata.opencode/autoinvoke: false` is not valid
  YAML for this purpose).

## Body

- Start with when to use it, then the workflow in numbered steps.
- Put decision criteria and checklists in the body; put long reference material
  in `references/` and link it by relative path.
- Include the exact commands the agent should run, with placeholders marked,
  e.g. `chezmoi apply -- .config/opencode/skills/<skill-id>/SKILL.md`.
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
4. Report: files created/changed, trigger-test outcomes, unresolved gaps.
