---
name: ue5-context-bootstrap
description: Install or refresh UE5 rules in project AGENTS.md or CLAUDE.md
---

# UE5 Context Bootstrap

Edit Agent context only; never modify product code or assets.

## Inspect

- Existing project `AGENTS.md`, `CLAUDE.md`, and nested Agent context
- `.uproject`, engine association, plugins, `Source/*.Target.cs`, `Source/**/*.Build.cs`, and module layout
- Repo build, test, cook, package, editor automation, and log tooling
- Blueprint or asset automation capabilities actually present
- PCG plugin, graphs, generators, runtime use, and project requirements, when applicable

## Write Context

1. Read `references/context-candidates.md` and use `assets/project-ue5-context.md` as the section outline.
2. Default to the nearest applicable `AGENTS.md`; update `CLAUDE.md` only when present or requested.
3. Include only rules supported by project files, commands, tools, explicit user requirements, or listed user defaults.
4. Merge into existing context without duplicating or replacing unrelated rules; omit unused template headings and placeholders.

## Boundaries

- Copy repo commands and paths exactly; never install placeholder UE commands
- Never reference this user-level Skill or its local paths in generated project context
- Omit generic Unreal API knowledge
- Include PCG building rules only when the project uses PCG for buildings
- Do not install helper scripts or hooks unless requested

## Verification

- Every referenced path, command, module, plugin, and tool exists or was explicitly supplied by the user
- Output is self-contained and placeholder-free; every retained rule is project-specific, a listed user default, or prevents an observed project failure
