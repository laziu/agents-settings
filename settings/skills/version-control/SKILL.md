---
name: version-control
description: Create commits or changelists, merge branches, or apply a change step by step for the user to review and commit
---

# Version Control

## Change Records

- Commit only the staged index when it is non-empty; otherwise group the worktree into logical units and commit one unit at a time
- Split formatting, refactors, behavior changes, and dependency updates into separate units when practical; use patch staging for mixed files
- Keep mechanical substitutions (a rename and every text replacement that follows from it) in one unit with nothing else, so its diff can be checked by pattern; put content changes to the same files in a later unit
- Perforce: one pending changelist per logical unit
- Stop on secrets, conflicts outside a merge flow, or a hunk that cannot be split safely

## Stepwise Changes

When the user wants to review and commit a change step by step:

1. Split the plan into steps that are one Change Records unit each, and show the list
2. Order the steps so the repository works after each one; delete a file only after every step that reads it
3. Apply one step per response: verify it, stage only the changes the step made, suggest a commit message, and stop. Do not commit. When a file also holds changes from outside the step, stage the step's hunks alone and leave the rest unstaged
4. Apply requested corrections within the same step and restage
5. On resume, check the repository state first; the user may have split or amended the commit

## Merge Flow

When asked to merge a source branch into a target branch:

1. Treat the request as approval for the merge commit and for conflict-fix commits on the source branch
2. Stop if out-of-scope dirty or staged work exists
3. Check out the target and run `git merge --no-ff --no-commit <source>`
4. If clean, commit the merge; never fast-forward
5. On conflicts, abort the merge, check out the source, and commit fixes there without taking content from the target; leave a conflict that cannot be resolved that way unfixed and report its files
6. Stop on the source branch so the user can run an interactive rebase; retry the merge only on explicit follow-up
