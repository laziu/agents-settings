# Profile Format

Output contract for both generators.

## Rules

- Cache one selected method per task without unused alternatives; if a selection fails, rerun the generator to replace it
- Exception: `Agent CLIs` lists every agent CLI that starts, since callers choose the target
- Include only cross-project choices that avoid repeated probing or failed commands
- Probe software to resolve decisions; emit no inventory or versions
- Exclude project-specific tools, credentials, services, environment values, and volatile state
- Project instructions and current observations override this cache

## Existing Profile

- Generators own the `Generated:` line and the `- <Key>:` lines for keys in both scripts' owned-key list
- Replace owned lines in place, append missing ones to the end of their section, drop owned keys the current generator does not emit, and restore a missing `Generated:` line above the first section
- Keep all other lines verbatim
- `## Subscriptions` is user-owned; its `- Plans:` line lists this machine's agent subscription plans, which the `agent-routing` Skill reads to choose models
- Abort without writing if the title, `## Host`, or `## Tasks` is missing, or if an owned key repeats; tell the user to move the file to `local-environment.save.md`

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
