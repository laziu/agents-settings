---
name: version-control
description: Create commits or changelists, merge branches, or apply changes step by step for the user to review and commit
---

# Version Control

## Change Records

- If the index has staged changes, commit only those; otherwise split the worktree into logical units and commit one at a time
- Separate formatting, refactors, behavior changes, and dependency updates when practical; use patch staging for mixed files
- Isolate each mechanical substitution (a rename and all resulting text replacements) in its own unit so its diff can be checked by pattern; put other edits to those files in a later unit
- Perforce: create one pending changelist per logical unit
- Stop on secrets, conflicts outside a merge flow, or hunks that cannot be split safely

## Stepwise Changes

When the user wants to review and commit step by step:

1. Split the plan into steps of one Change Records unit each and show the list
2. Order steps so the repo works after each; delete a file only after every step that reads it
3. Do one step per turn: apply, verify, stage only its changes (leaving changes from outside the step unstaged), suggest a commit message, and stop without committing
4. Make requested revisions in the current step and restage
5. On resume, inspect repo state first; the user may have split or amended the commit

## Merge Flow

When asked to merge a source branch into a target branch:

1. Treat the request as approval for the merge commit and conflict-fix commits on the source branch
2. Stop if out-of-scope dirty or staged work exists
3. Check out the target and run `git merge --no-ff --no-commit <source>`
4. If clean, commit the merge; never fast-forward
5. On conflicts, abort the merge, check out the source, and commit fixes there without taking content from the target; leave any conflict that cannot be resolved this way unfixed and report its files
6. Stop on the source branch so the user can run an interactive rebase; retry the merge only on explicit follow-up
