---
description: Create a focused commit from the current changes
---

Create a commit for the current changes.

1. Inspect `git status`, `git diff`, and `git diff --cached`.
2. If nothing is staged, stage only the files that belong to this change. Do not
   include unrelated edits, generated files, or secrets.
3. Write a commit message in the repository's existing convention. If there is
   no convention, use a concise imperative subject under 72 characters, a blank
   line, and a body explaining what and why.
4. Do not add a co-author trailer unless the repository already uses one.
5. Show the final message and the staged file list. Do not push.

Scope: $ARGUMENTS
