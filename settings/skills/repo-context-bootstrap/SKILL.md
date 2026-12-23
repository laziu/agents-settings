---
name: repo-context-bootstrap
description: Initialize or refresh repo Agent context (AGENTS/CLAUDE files, source index, JetBrains IDE links).
---

# Repo Context Bootstrap

Keep personal workflow choices, model assignments, and token strategy out of the target repo.

## Rules

- Read existing `AGENTS.md`, `CLAUDE.md`, `.agents/index/`, and project docs first.
- Default target: `AGENTS.md`; add `CLAUDE.md` only when requested, and update it if present.
- Base Agent context on `assets/project-context-template.md`; omit irrelevant sections and examples.
- Keep repo-local facts: structure, commands, verification, boundaries, conventions.
- Merge into existing files without deleting unrelated rules or duplicating sections.
- Never name profile-local Skills or paths in generated repo context; copy only rules the repo needs.
- Create `.agents/index/` only when requested; refresh it whenever it already exists.
- Follow the existing index format. Read `references/source-index.md` before creating or redesigning an index.
- Reference `.agents/index/` from Agent context whenever an index exists.
- Do not install scripts or hooks by default.

## JetBrains IDE Links

JetBrains AI tools ignore profile-level instructions. Only when the user uses them in the repo, link each path to the installed profile `AGENTS.md` (e.g., `~/.claude/AGENTS.md`):

- GitHub Copilot plugin: `.github/copilot-instructions.md`
- Junie: `.junie/guidelines.md`
- JetBrains AI Chat: `.ai/rules/harness.md`

These links are local-only: add them to `.git/info/exclude`. If a link path is already a regular file, report it instead of replacing it.
