# Profile Format

Use this file as the output contract for both generators.

## Rules

- Cache one currently selected method per task. `Agent CLIs` is the exception: it lists every agent CLI that starts, because the caller chooses the target.
- Include only cross-project choices that avoid repeated probing or failed commands.
- Probe software to resolve decisions; do not emit an inventory or versions.
- Do not list unused alternatives. If a selection fails, rerun the generator and replace it with the newly resolved method.
- Exclude project-specific tools, credentials, services, environment values, and volatile state.
- Let project instructions and current observations override the cache.

## Existing Profile

- Generators own the `Generated:` line and the `- <Key>:` lines listed in both scripts' owned-key list
- Replace owned lines in place, append missing ones to the end of their section, and drop owned keys the current generator does not emit
- Restore a missing `Generated:` line above the first section
- Keep every other line unchanged
- `## Subscriptions` belongs to the user. Its `- Plans:` line lists the agent subscription plans on this machine, which the `agent-routing` Skill reads to choose models
- Stop without writing when the title, `## Host`, or `## Tasks` heading is missing or an owned key repeats; tell the user to move the file to `local-environment.save.md`

## Example

```markdown
# Local Environment

Generated: `2026-07-13T19:32:24+09:00`; project/session context wins.

## Host

- Platform: Windows X64 (Windows paths)
- Shell: `pwsh`
- POSIX shell: WSL `bash` (translate paths)

## Tasks

- Text search: `rg`
- Files: `rg --files`
- JSON: PowerShell (`ConvertFrom-Json`, `ConvertTo-Json`)
- VCS: `git`
- Scripting: `python`
- JavaScript: `node`
- Raster: `magick`
- Media: `ffmpeg`
- Agent CLIs: `claude`, `codex`
```
