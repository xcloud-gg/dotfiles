---
name: Git Workflow
description: Use when branching, rebasing, resolving conflicts, splitting commits, or preparing a pull request and the history must not be lost
---

# Git workflow

Use for commits, branches, history cleanup, conflicts, and pull requests.

## Inspect before acting

```sh
git status --short --branch
git log --oneline --graph --decorate -20
git diff
git diff --cached
git remote -v
```

Know what is staged, what is untracked, and which branch you are on. Never run a
history-rewriting command on a shared branch.

## Commits

- One logical change per commit. Do not mix refactoring with behavior changes.
- Stage specific paths; avoid `git add -A` when unrelated files exist.
- Subject in the imperative, under ~72 characters. Body explains what and why.
- Follow the repository's existing convention if there is one.
- Never commit secrets, build output, or editor files.

## Branches and history

- Branch from the current default unless told otherwise.
- Rebase your own unpushed branch to stay current; merge shared branches.
- Use `git rebase -i` to tidy local commits before review.
- `git push --force-with-lease` only on your own branch, never on `main`.
- Resolve conflicts by understanding both sides; never discard the other side
  blindly. Re-run tests after resolving.

## Pull requests

Include: what changed, why, how it was verified, migration or rollback notes,
and the areas a reviewer should focus on. Keep the diff focused. Link the issue.

## Recovery

- `git reflog` finds lost commits.
- `git stash push -m "..."` before an experiment; `git stash pop` to restore.
- `git restore <path>` discards working-tree changes; confirm first.
- `git revert` is safer than rewriting shared history.

## Verify and report

After any history or branch operation: `git status --short --branch`,
`git log --oneline -5`, re-run the affected tests, and state what was not
verified (e.g. remote state you could not fetch).

Force-pushes, shared-history rewrites, and deleting branches with unmerged work
stay behind the approval gate in `AGENTS.md`; the branch-specific rules above
are the additions.
